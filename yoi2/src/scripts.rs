// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Package install scripts (pkg_preinst, pkg_postinst, pkg_prerm,
//! pkg_postrm), run by Portage's `ebuild` command on the installed package's
//! vdb entry (C50), and Portage's `env-update`.
//!
//! yoi does not run bash itself: Portage already knows how to load the
//! saved build environment (environment.bz2) and call a phase.  But that
//! takes about a second, and most scripts only refresh a cache of icons, menus
//! or fonts: those are recognised, and done once at the end (C79), as pacman
//! does with its hooks.

use crate::merge::Notes;
use std::collections::BTreeSet;
use std::ffi::OsStr;
use std::fs;
use std::io::{self, Write};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::Mutex;

/// Who runs the scripts: Portage's `ebuild` command, or nobody.
pub struct Scripts {
    ebuild: Option<PathBuf>,
    /// What the scripts that were recognised ask for, for `finish`.
    hooks: Mutex<BTreeSet<Hook>>,
}

/// Work shared by many packages: once per transaction is enough.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum Hook {
    Desktop,
    Fonts,
    Gio,
    Icons,
    Mime,
    Pixbuf,
    Schemas,
    Udev,
}

impl Hook {
    /// Where a package has files if it needs this.
    fn dir(self) -> &'static str {
        match self {
            Hook::Desktop => "/usr/share/applications/",
            Hook::Fonts => "/fonts/",
            Hook::Gio => "/gio/modules/",
            Hook::Icons => "/usr/share/icons/",
            Hook::Mime => "/usr/share/mime/",
            Hook::Pixbuf => "/gdk-pixbuf-2.0/",
            Hook::Schemas => "/usr/share/glib-2.0/schemas/",
            Hook::Udev => "/udev/",
        }
    }
}

const XDG: &[Hook] = &[Hook::Desktop, Hook::Icons, Hook::Mime];
const GNOME: &[Hook] = &[Hook::Desktop, Hook::Icons, Hook::Mime, Hook::Schemas, Hook::Pixbuf, Hook::Gio];

/// What a call in a script does, when it is one of the usual ones of Gentoo's
/// eclasses.
fn usual_call(call: &str) -> Option<&'static [Hook]> {
    Some(match call {
        "xdg_pkg_preinst" | "xdg_pkg_postinst" | "xdg_pkg_postrm" => XDG,
        "ecm_pkg_preinst" | "ecm_pkg_postinst" | "ecm_pkg_postrm" => XDG,
        "gnome2_pkg_preinst" | "gnome2_pkg_postinst" | "gnome2_pkg_postrm" => GNOME,
        "xdg_desktop_database_update" => &[Hook::Desktop],
        "xdg_icon_cache_update" => &[Hook::Icons],
        "xdg_mimeinfo_database_update" => &[Hook::Mime],
        "gnome2_schemas_savelist" | "gnome2_schemas_update" => &[Hook::Schemas],
        "gnome2_gdk_pixbuf_savelist" | "gnome2_gdk_pixbuf_update" => &[Hook::Pixbuf],
        "gnome2_giomodule_cache_update" => &[Hook::Gio],
        "font_pkg_postinst" => &[Hook::Fonts],
        "udev_reload" => &[Hook::Udev],
        _ => return None,
    })
}

/// The hooks that stand for `phase`; `None` when it does anything else.
/// `env` is the saved build environment, as bash prints it.
fn usual(env: &str, phase: &str) -> Option<BTreeSet<Hook>> {
    let head = format!("pkg_{phase} ()");
    let mut lines = env.lines().skip_while(|l| l.trim_end() != head).skip(1).map(str::trim);
    if lines.next()? != "{" {
        return None;
    }
    let mut hooks = BTreeSet::new();
    for l in lines {
        let call = l.trim_end_matches(';').trim_end_matches(" \"$@\"");
        match call {
            "}" => return Some(hooks),
            // Fonts of the X server only; other packages have no FONT.
            "xorg-3_pkg_postinst" | "xorg-3_pkg_postrm" => {
                let font = |l: &str| l.starts_with("FONT=") || l.starts_with("declare") && l.contains(" FONT=");
                if env.lines().any(font) {
                    return None;
                }
            }
            _ => hooks.extend(usual_call(call)?),
        }
    }
    None
}

/// `usual` for a compressed environment, with the bzip2 that Portage needs too.
fn usual_bz2(env: &[u8], phase: &str) -> Option<BTreeSet<Hook>> {
    let mut child =
        Command::new("bzip2").arg("-dc").stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn().ok()?;
    let mut stdin = child.stdin.take()?;
    let out = std::thread::scope(|s| {
        s.spawn(move || stdin.write_all(env));
        child.wait_with_output().ok()
    })?;
    if !out.status.success() {
        return None;
    }
    usual(&String::from_utf8_lossy(&out.stdout), phase)
}

impl Scripts {
    /// `YOI_EBUILD` names the command (empty: never run scripts); else
    /// `ebuild` is looked up in PATH.
    pub fn detect() -> Scripts {
        let ebuild = match std::env::var_os("YOI_EBUILD") {
            Some(v) if v.is_empty() => None,
            Some(v) => Some(PathBuf::from(v)),
            None => find_in_path("ebuild"),
        };
        Scripts { ebuild, hooks: Mutex::default() }
    }

    /// Runs scripts with this command (tests, or a Portage outside PATH).
    pub fn with(ebuild: PathBuf) -> Scripts {
        Scripts { ebuild: Some(ebuild), hooks: Mutex::default() }
    }

    /// Never runs anything (`--no-scripts`).
    pub fn none() -> Scripts {
        Scripts { ebuild: None, hooks: Mutex::default() }
    }

    /// Whether the package's preinst does nothing but note its files for a
    /// postinst that `run` recognises too.
    pub fn skip_preinst(&self, env: Option<&[u8]>) -> bool {
        self.ebuild.is_some() && env.and_then(|e| usual_bz2(e, "preinst")).is_some()
    }

    /// Whether the script is one of the usual ones: noted, for `finish`.
    fn is_usual(&self, vdb_dir: &Path, phase: &str) -> bool {
        let read = |k| fs::read(vdb_dir.join(k)).ok();
        let found = read("environment.bz2").filter(|_| self.ebuild.is_some()).and_then(|e| usual_bz2(&e, phase));
        let (Some(hooks), Some(files)) = (found, read("CONTENTS")) else { return false };
        let files = String::from_utf8_lossy(&files);
        self.hooks.lock().unwrap().extend(hooks.into_iter().filter(|h| files.contains(h.dir())));
        true
    }

    /// Once, after the last package: what the usual scripts asked for.
    pub fn finish(&self, root: &Path) -> Notes {
        let hooks = std::mem::take(&mut *self.hooks.lock().unwrap());
        std::thread::scope(|s| {
            let all: Vec<_> = hooks.into_iter().map(|h| s.spawn(move || run_hook(h, root))).collect();
            all.into_iter().filter_map(|h| h.join().unwrap_or_else(|_| Err("a cache was not refreshed".into())).err()).collect()
        })
    }

    /// Runs `phase` of the package installed in `vdb_dir` if it defines
    /// it. A failure is noted, not fatal: the files are already in place.
    pub fn run(&self, root: &Path, vdb_dir: &Path, phase: &str, env: &[(&str, &OsStr)], notes: &mut Notes) {
        if let Err(e) = self.call(root, vdb_dir, phase, env, notes) {
            notes.push(e);
        }
    }

    /// pkg_preinst on the unpacked `image` before it is merged, as Portage
    /// does: its build dir, under `tmp`, gets `image` as `${D}`. An error if
    /// the script fails: that is how a package refuses to be installed.
    pub fn preinst(&self, root: &Path, vdb_dir: &Path, image: &Path, tmp: &Path, notes: &mut Notes) -> io::Result<()> {
        let build = vdb_dir
            .parent()
            .and_then(Path::file_name)
            .zip(vdb_dir.file_name())
            .map(|(cat, pf)| tmp.join("portage").join(cat).join(pf));
        let linked = build.as_ref().is_some_and(|b| {
            fs::create_dir_all(b).is_ok() && std::os::unix::fs::symlink(image, b.join("image")).is_ok()
        });
        if !linked {
            notes.push(format!("{}: pkg_preinst not run (no build dir in {})", vdb_dir.display(), tmp.display()));
            return Ok(());
        }
        self.call(root, vdb_dir, "preinst", &[("PORTAGE_TMPDIR", tmp.as_os_str())], notes)
            .map_err(|e| io::Error::other(format!("{e}, not installed")))
    }

    /// `Err`: the script ran and failed.
    fn call(&self, root: &Path, vdb_dir: &Path, phase: &str, env: &[(&str, &OsStr)], notes: &mut Notes) -> Result<(), String> {
        if !defines(vdb_dir, phase) {
            return Ok(());
        }
        if phase != "preinst" && self.is_usual(vdb_dir, phase) {
            return Ok(());
        }
        let pf = vdb_dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        let cpv = format!(
            "{}/{pf}",
            vdb_dir.parent().and_then(Path::file_name).map(|n| n.to_string_lossy()).unwrap_or_default()
        );
        let Some(ebuild) = &self.ebuild else {
            notes.push(format!("{cpv}: pkg_{phase} not run (no Portage `ebuild` command)"));
            return Ok(());
        };
        let file = vdb_dir.join(format!("{pf}.ebuild"));
        if !file.is_file() {
            notes.push(format!("{cpv}: pkg_{phase} not run ({pf}.ebuild missing from the package)"));
            return Ok(());
        }
        match command(ebuild, root).arg(&file).arg(phase).envs(env.iter().copied()).status() {
            Ok(s) if s.success() => return Ok(()),
            Ok(s) => return Err(format!("{cpv}: pkg_{phase} failed ({s})")),
            Err(e) => notes.push(format!("{cpv}: pkg_{phase} not run ({}: {e})", ebuild.display())),
        }
        Ok(())
    }

    /// Portage's `env-update`, next to its `ebuild` or in PATH: /etc/env.d
    /// goes into /etc/profile.env and /etc/ld.so.conf.
    pub fn env_update(&self, root: &Path, notes: &mut Notes) {
        let tool = self.ebuild.as_ref().and_then(|e| {
            Some(e.with_file_name("env-update")).filter(|p| p.is_file()).or_else(|| find_in_path("env-update"))
        });
        let done = tool.is_some_and(|t| command(&t, root).stdout(Stdio::null()).status().is_ok_and(|s| s.success()));
        if !done {
            notes.push("/etc/env.d changed: run env-update".into());
        }
    }
}

/// As the eclasses do it; a tool that is not installed has nothing to refresh.
fn run_hook(hook: Hook, root: &Path) -> Result<(), String> {
    let run = |tool: &str, args: &[&OsStr]| -> Result<Vec<u8>, String> {
        let Some(path) = find_in_path(tool) else { return Ok(Vec::new()) };
        // Written again anyway after a crash (Gentoo bug 819783).
        let out = command(&path, root).args(args).env("PKGSYSTEM_ENABLE_FSYNC", "0").stderr(Stdio::null()).output();
        match out {
            Ok(o) if o.status.success() => Ok(o.stdout),
            Ok(o) => Err(format!("{tool} failed ({})", o.status)),
            Err(e) => Err(format!("{tool}: {e}")),
        }
    };
    let on_dir = |tool: &str, args: &[&str], dir: &str| {
        let dir = root.join(dir);
        if !dir.is_dir() {
            return Ok(());
        }
        let args: Vec<&OsStr> = args.iter().map(OsStr::new).chain([dir.as_os_str()]).collect();
        run(tool, &args).map(|_| ())
    };
    let running = root == Path::new("/");
    match hook {
        Hook::Desktop => on_dir("update-desktop-database", &["-q"], "usr/share/applications"),
        Hook::Mime => on_dir("update-mime-database", &[], "usr/share/mime"),
        Hook::Schemas => on_dir("glib-compile-schemas", &["--allow-any-name"], "usr/share/glib-2.0/schemas"),
        Hook::Gio => on_dir("gio-querymodules", &[], "usr/lib/gio/modules"),
        Hook::Fonts if running => run("fc-cache", &[OsStr::new("-s")]).map(|_| ()),
        Hook::Udev if running && Path::new("/run/udev").is_dir() => {
            run("udevadm", &[OsStr::new("control"), OsStr::new("--reload")]).map(|_| ())
        }
        Hook::Fonts | Hook::Udev => Ok(()),
        Hook::Pixbuf => {
            let dir = root.join("usr/lib/gdk-pixbuf-2.0/2.10.0");
            let list = if dir.is_dir() { run("gdk-pixbuf-query-loaders", &[])? } else { Vec::new() };
            if list.is_empty() {
                return Ok(());
            }
            let tmp = dir.join("loaders.cache.yoi");
            fs::write(&tmp, list).and_then(|_| fs::rename(&tmp, dir.join("loaders.cache"))).map_err(|e| format!("{}: {e}", tmp.display()))
        }
        Hook::Icons => {
            let mut failed = Ok(());
            for theme in fs::read_dir(root.join("usr/share/icons")).into_iter().flatten().flatten().map(|e| e.path()) {
                if theme.join("index.theme").is_file() {
                    failed = failed.and(run("gtk-update-icon-cache", &[OsStr::new("-qf"), theme.as_os_str()]).map(|_| ()));
                } else if fs::read_dir(&theme).is_ok_and(|mut d| d.all(|e| e.is_ok_and(|e| e.file_name() == "icon-theme.cache"))) {
                    let _ = fs::remove_dir_all(&theme); // an uninstalled theme
                }
            }
            failed
        }
    }
}

/// A command on `root`, out of reach of the terminal's Ctrl-C: yoi finishes
/// the package, then stops.
pub fn command(program: &Path, root: &Path) -> Command {
    let mut root_s = root.to_string_lossy().into_owned();
    if !root_s.ends_with('/') {
        root_s.push('/');
    }
    let mut cmd = Command::new(program);
    // A background process group may not read from the terminal.
    cmd.env("ROOT", root_s).process_group(0).stdin(Stdio::null());
    cmd
}

/// Whether the vdb entry's DEFINED_PHASES lists `phase`.
pub fn defines(vdb_dir: &Path, phase: &str) -> bool {
    fs::read_to_string(vdb_dir.join("DEFINED_PHASES"))
        .map(|s| s.split_whitespace().any(|p| p == phase))
        .unwrap_or(false)
}

fn find_in_path(name: &str) -> Option<PathBuf> {
    std::env::var_os("PATH")?
        .to_str()?
        .split(':')
        .filter(|d| !d.is_empty())
        .map(|d| Path::new(d).join(name))
        .find(|p| p.is_file())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn usual_scripts() {
        let hooks = |body: &str, before: &str| usual(&format!("{before}\npkg_postinst () \n{{ \n{body}\n}}\npkg_postrm () \n{{ \n    :\n}}\n"), "postinst");
        let set = |h: &[Hook]| Some(h.iter().copied().collect::<BTreeSet<_>>());
        assert_eq!(hooks("    xdg_pkg_postinst \"$@\"", ""), set(XDG));
        assert_eq!(hooks("    xdg_icon_cache_update;\n    udev_reload", ""), set(&[Hook::Icons, Hook::Udev]));
        // One line more, and it is Portage's.
        assert_eq!(hooks("    xdg_pkg_postinst;\n    elog \"read this\"", ""), None);
        assert_eq!(hooks("    use gtk && xdg_icon_cache_update", ""), None);
        assert_eq!(hooks("    xorg-3_pkg_postinst \"$@\"", "declare -- PN=\"libX11\""), set(&[]));
        assert_eq!(hooks("    xorg-3_pkg_postinst \"$@\"", "declare -- FONT=\"yes\""), None);
        assert_eq!(usual("nothing here", "postinst"), None);
        assert_eq!(usual("pkg_postinst () \n{ \n    xdg_pkg_postinst", "postinst"), None, "cut short");
    }
}
