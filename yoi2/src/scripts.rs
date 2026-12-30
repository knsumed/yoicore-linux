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
use crate::runner::{Job, Runner};
use std::collections::BTreeSet;
use std::ffi::OsStr;
use std::fs;
use std::io::{self, Write};
use std::os::unix::fs::PermissionsExt;
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::Mutex;

/// Portage's commands are not in PATH: they are for yoi only (C101).
const ENGINE: &str = "/usr/lib/yoi/ebuild";
/// Its settings, from app-misc/yoicore-sets.
const ENGINE_CONFIG: &str = "/usr/share/yoicore/engine";

/// Who runs the scripts: Portage's `ebuild` command, or nobody.
pub struct Scripts {
    ebuild: Option<PathBuf>,
    /// What the scripts that were recognised ask for, for `finish`.
    hooks: Mutex<BTreeSet<Hook>>,
    /// Postinsts that make an initramfs: `finish` runs them, in this order.
    initramfs: Mutex<Vec<(Initramfs, PathBuf, String)>>,
    runner: Runner,
}

/// What a postinst with Gentoo's dist-kernel eclass makes an initramfs for.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum Initramfs {
    /// Kernel modules: at most for the kernel they are built for.
    Module,
    /// Firmware: for every installed kernel.
    All,
    /// The kernel itself, which its script puts into /boot.
    Kernel,
}

/// The version that is replaced, for ebuild_server.py: Portage would look in
/// the vdb, where the new one is by then.
const REPLACING: &str = "YOI_REPLACING";

/// Tells `ebuild_server.py` that a later script makes the initramfs.
const LATER: (&str, &str) = ("YOI_INITRAMFS", "later");

/// Work shared by many packages: once per transaction is enough.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum Hook {
    Desktop,
    /// `env-update`, after packages were removed.
    Env,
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
            Hook::Env => "/etc/env.d/",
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
        "font_pkg_postinst" | "font_pkg_postrm" => &[Hook::Fonts],
        // Only a check for Java developers.
        "java-pkg-2_pkg_preinst" | "java-pkg-opt-2_pkg_preinst" => &[],
        "udev_reload" => &[Hook::Udev],
        _ => return None,
    })
}

/// What a script asks for, when all of it is known here.
#[derive(Debug, Default, PartialEq)]
pub struct Usual {
    hooks: BTreeSet<Hook>,
    says: Vec<Say>,
}

#[derive(Debug, PartialEq)]
enum Say {
    Text(String),
    /// `optfeature_header`: shown if one of the next is.
    Header(String),
    /// `optfeature`: what for, and the packages, any one of them.
    Optional(String, Vec<String>),
}

/// Reads scripts as bash prints them: one command a line, and `if` blocks.
struct Reader<'a> {
    env: &'a str,
    /// ROOT without its last slash, and whether nothing is replaced.
    root: &'a str,
    fresh: bool,
    /// How many functions deep.
    depth: u8,
    /// Functions defined in the script itself.
    functions: Vec<(&'a str, Usual)>,
    found: Usual,
}

/// The hooks and messages that stand for `phase`; `None` when it does
/// anything else.  `env` is the saved build environment, as bash prints it.
fn usual(env: &str, phase: &str, root: &str, fresh: bool) -> Option<Usual> {
    let mut r = Reader { env, root: root.trim_end_matches('/'), fresh, depth: 0, functions: Vec::new(), found: Usual::default() };
    r.function(&format!("pkg_{phase}"))?;
    Some(r.found)
}

/// The lines of a function, after its `{`.
fn body<'a>(env: &'a str, name: &str) -> Option<impl Iterator<Item = &'a str>> {
    let head = format!("{name} ()");
    let mut lines = env.lines().skip_while(move |l| l.trim_end() != head).skip(1).map(str::trim);
    (lines.next()? == "{").then_some(lines)
}

impl<'a> Reader<'a> {
    /// A function of the saved environment.
    fn function(&mut self, name: &str) -> Option<()> {
        let mut lines = body(self.env, name).filter(|_| self.depth < 8)?;
        self.depth += 1;
        let end = self.block(&mut lines, true)?;
        self.depth -= 1;
        (end == "}").then_some(())
    }

    /// The words of a command. Of the expansions only `${NAME}` in quotes, for
    /// a variable with plain text; `None` if there is anything else.
    fn words(&self, s: &str) -> Option<Vec<String>> {
        let (mut out, mut word, mut quote, mut any) = (Vec::new(), String::new(), None, false);
        let mut chars = s.chars();
        while let Some(c) = chars.next() {
            match (quote, c) {
                (Some(q), c) if c == q => quote = None,
                (Some('\''), c) => word.push(c),
                (Some(_), '$') => {
                    let (name, rest) = chars.as_str().strip_prefix('{')?.split_once('}')?;
                    word.push_str(self.variable(name)?);
                    chars = rest.chars();
                }
                (_, '$' | '`') => return None,
                (Some(_), '\\') => match chars.next()? {
                    c @ ('$' | '`' | '"' | '\\') => word.push(c),
                    c => word.extend(['\\', c]),
                },
                (None, '\\') => word.push(chars.next()?),
                (Some(_), c) => word.push(c),
                (None, '"' | '\'') => (quote, any) = (Some(c), true),
                (None, ' ') => {
                    if any || !word.is_empty() {
                        out.push(std::mem::take(&mut word));
                    }
                    any = false;
                }
                (None, ';' | '&' | '|' | '<' | '>' | '(' | ')' | '*' | '?' | '{' | '~' | '#') => return None,
                (None, c) => word.push(c),
            }
        }
        if any || !word.is_empty() {
            out.push(word);
        }
        quote.is_none().then_some(out)
    }

    fn variable(&self, name: &str) -> Option<&str> {
        match name {
            "ROOT" | "EROOT" => return Some(self.root),
            "EPREFIX" => return Some(""),
            // Of the build, not of this system.
            "D" | "ED" | "T" | "S" | "WORKDIR" | "FILESDIR" | "REPLACING_VERSIONS" => return None,
            _ => {}
        }
        let of = |l: &'a str| l.strip_prefix("declare -")?.split_once(' ')?.1.strip_prefix(name)?.strip_prefix("=\"")?.strip_suffix('"');
        self.env.lines().find_map(of).filter(|v| !v.contains(['$', '`', '"', '\\']))
    }

    /// Up to the line that ends the block, which is returned.  With `run`
    /// false its commands do not count: that branch is not taken.
    fn block(&mut self, lines: &mut dyn Iterator<Item = &'a str>, run: bool) -> Option<&'a str> {
        while let Some(l) = lines.next() {
            let l = l.trim_end_matches(';');
            if matches!(l, "}" | "fi" | "else" | "done") || l.starts_with("elif ") {
                return Some(l);
            }
            // Over nothing.
            if self.fresh && l.starts_with("for ") && l.ends_with(" in ${REPLACING_VERSIONS}") {
                if lines.next()? != "do" || self.block(lines, false)? != "done" {
                    return None;
                }
                continue;
            }
            if let Some(name) = l.strip_prefix("function ").and_then(|l| l.strip_suffix(" ()")) {
                let before = std::mem::take(&mut self.found);
                if lines.next()? != "{" || self.block(lines, true)? != "}" {
                    return None;
                }
                let body = std::mem::replace(&mut self.found, before);
                self.functions.push((name, body));
                continue;
            }
            let Some(cond) = l.strip_prefix("if ") else {
                // A block that bash prints on several lines, or their end.
                if l == "do" || l.ends_with(" do") || l.ends_with('{') || l.starts_with("case ") || l.contains("<<") {
                    return None;
                }
                if run {
                    self.command(l)?;
                }
                continue;
            };
            let yes = !run || self.holds(cond.strip_suffix("; then")?)?;
            let mut end = self.block(lines, run && yes)?;
            if end == "else" {
                end = self.block(lines, run && !yes)?;
            }
            if end != "fi" {
                return None;
            }
        }
        None
    }

    fn holds(&self, cond: &str) -> Option<bool> {
        if cond.contains(" && ") && cond.contains(" || ") {
            return None; // bash reads these from left to right
        }
        if let Some((a, b)) = cond.rsplit_once(" || ") {
            return Some(self.holds(a)? || self.holds(b)?);
        }
        if let Some((a, b)) = cond.rsplit_once(" && ") {
            return Some(self.holds(a)? && self.holds(b)?);
        }
        if let Some(c) = cond.strip_prefix("! ") {
            return self.holds(c).map(|yes| !yes);
        }
        match cond {
            "[[ -n ${REPLACING_VERSIONS} ]]" | "[[ -n \"${REPLACING_VERSIONS}\" ]]" if self.fresh => return Some(false),
            "[[ -z ${REPLACING_VERSIONS} ]]" | "[[ -z \"${REPLACING_VERSIONS}\" ]]" if self.fresh => return Some(true),
            "[[ -n ${ROOT} ]]" | "[[ -n \"${ROOT}\" ]]" => return Some(!self.root.is_empty()),
            "[[ -z ${ROOT} ]]" | "[[ -z \"${ROOT}\" ]]" => return Some(self.root.is_empty()),
            _ if self.fresh && cond.starts_with("ver_replacing ") => return Some(false),
            _ => {}
        }
        if let Some(atom) = cond.strip_prefix("has_version ") {
            let atom = self.words(atom).filter(|w| w.len() == 1 && w[0].contains('/'))?.remove(0);
            let there = installed(Path::new(if self.root.is_empty() { "/" } else { self.root }), &atom);
            // `installed` does not look at the version, slot or USE flags.
            return (!there || !atom.contains(['<', '>', '=', '~', '[', ':'])).then_some(there);
        }
        let flag = cond.strip_prefix("use ").filter(|f| !f.contains([' ', '$', '"', '\'', '!']))?;
        let list = self.env.lines().find_map(|l| l.strip_prefix("declare -")?.split_once(" USE=\"").filter(|p| p.0.len() < 4))?;
        Some(list.1.trim_end_matches('"').split(' ').any(|f| f == flag))
    }

    fn command(&mut self, l: &str) -> Option<()> {
        if l.starts_with("use ") || l.starts_with("! use ") {
            let (cond, then) = l.split_once(" && ")?;
            return if self.holds(cond)? { self.command(then) } else if then.contains(" || ") { None } else { Some(()) };
        }
        // What yoi does itself is noted if it fails.
        let call = l.split_once(" || die").map(|p| p.0).filter(|c| usual_call(c).is_some()).unwrap_or(l);
        let call = call.trim_end_matches(" \"$@\"");
        match call.strip_prefix("multilib_foreach_abi ").unwrap_or(call) {
            // Fonts of the X server only; other packages have no FONT.
            "xorg-3_pkg_postinst" | "xorg-3_pkg_postrm" => {
                let font = |l: &str| l.starts_with("FONT=") || l.starts_with("declare") && l.contains(" FONT=");
                if self.env.lines().any(font) {
                    return None;
                }
            }
            ":" | "debug-print-function ${FUNCNAME}" => {}
            _ if call.strip_prefix("local ").is_some_and(|v| v.chars().all(|c| c.is_ascii_alphanumeric() || c == '_')) => {}
            call => {
                if let Some((_, body)) = self.functions.iter().rev().find(|f| f.0 == call) {
                    if !body.says.is_empty() {
                        return None;
                    }
                    self.found.hooks.extend(body.hooks.iter().copied());
                    return Some(());
                }
                if let Some(hooks) = usual_call(call) {
                    self.found.hooks.extend(hooks);
                    return Some(());
                }
                // The script of an eclass that only calls others.
                if call.contains("_pkg_") && !call.contains(' ') {
                    return self.function(call);
                }
                let mut w = self.words(call)?.into_iter();
                match w.next()?.as_str() {
                    "elog" | "einfo" | "ewarn" => self.found.says.push(Say::Text(w.collect::<Vec<_>>().join(" "))),
                    "optfeature_header" => self.found.says.extend(w.next().map(Say::Header)),
                    "optfeature" => self.found.says.push(Say::Optional(w.next()?, w.collect())),
                    _ => return None,
                }
            }
        }
        Some(())
    }
}

/// The group or user that a package makes, as its eclass does.
#[derive(Debug, PartialEq)]
struct Account {
    db: &'static str,
    program: &'static str,
    name: String,
    args: Vec<String>,
    /// The option and the number it should have, if that is free.
    id: Option<(&'static str, String)>,
    /// Its home, relative to the image, with the mode and the group.
    home: Option<(String, u32, String)>,
}

fn account(env: &str) -> Option<Account> {
    let r = Reader { env, root: "", fresh: true, depth: 0, functions: Vec::new(), found: Usual::default() };
    // The eclass's script and nothing else.
    let only = |phase: &str, call: &str| {
        body(env, &format!("pkg_{phase}")).is_some_and(|l| l.take_while(|l| *l != "}").eq([format!("{call}_pkg_{phase} \"$@\"")]))
    };
    let get = |name: &str| r.variable(name).filter(|v| !v.starts_with('-') || *v == "-1");
    let id = |v: &str| (v != "-1").then(|| v.to_string());
    if only("preinst", "acct-group") && body(env, "pkg_postinst").is_none() {
        return Some(Account {
            db: "group",
            program: "groupadd",
            name: get("ACCT_GROUP_NAME").filter(|n| !n.is_empty())?.into(),
            args: vec!["--system".into()],
            id: id(get("_ACCT_GROUP_ID")?).map(|i| ("--gid", i)),
            home: None,
        });
    }
    if !only("preinst", "acct-user") || !only("postinst", "acct-user") || get("_ACCT_USER_HOME_OWNER") != Some("") {
        return None;
    }
    let groups: Vec<&str> = get("_ACCT_USER_GROUPS")?.split_whitespace().collect();
    let (first, more) = groups.split_first()?;
    let home = get("_ACCT_USER_HOME").filter(|h| h.starts_with('/') && !h.contains(".."))?;
    let mode = u32::from_str_radix(get("_ACCT_USER_HOME_PERMS")?, 8).ok()?;
    let args = [
        "--system", "--no-create-home", "--no-user-group", "--comment", get("_ACCT_USER_COMMENT")?, "--home-dir", home,
        "--shell", get("_ACCT_USER_SHELL")?, "--gid", first, "--groups", &more.join(","),
    ];
    Some(Account {
        db: "passwd",
        program: "useradd",
        name: get("ACCT_USER_NAME").filter(|n| !n.is_empty())?.into(),
        args: args.map(str::to_string).into(),
        id: id(get("_ACCT_USER_ID")?).map(|i| ("--uid", i)),
        home: (home != "/dev/null").then(|| (home[1..].to_string(), mode, first.to_string())),
    })
}

/// What of the usual there is in a script that Portage has to run.  When a
/// package is removed, those calls do nothing by themselves: they look for a
/// list that its preinst left in the environment, which yoi does not save.
fn hooks_in(env: &str, phase: &str) -> BTreeSet<Hook> {
    let head = format!("pkg_{phase} ()");
    let body = env.lines().skip_while(|l| l.trim_end() != head).skip(1).take_while(|l| *l != "}");
    let words = body.flat_map(|l| l.split(|c: char| c.is_whitespace() || c == ';'));
    words.filter_map(usual_call).flatten().copied().collect()
}

/// Whether some version of the package `atom` is installed.
fn installed(root: &Path, atom: &str) -> bool {
    let name = atom.split(['[', ':']).next().unwrap_or_default();
    let Ok(name) = crate::atom::Atom::parse(name) else { return false };
    let dir = fs::read_dir(root.join(crate::vdb::VDB).join(&name.category)).into_iter().flatten().flatten();
    dir.map(|e| e.file_name()).any(|f| {
        let f = f.to_string_lossy().into_owned();
        f.strip_prefix(&name.name).and_then(|r| r.strip_prefix('-')).is_some_and(|v| v.starts_with(|c: char| c.is_ascii_digit()))
    })
}

/// The messages, as Portage shows them.
fn show(root: &Path, says: &[Say]) {
    let mut header = Some("Install additional packages for optional runtime features:");
    for s in says {
        match s {
            Say::Text(t) => crate::say!(" * {t}"),
            Say::Header(h) => header = Some(h),
            Say::Optional(what, any) if !any.iter().any(|all| all.split(' ').all(|a| installed(root, a))) => {
                if let Some(h) = header.take() {
                    crate::say!(" * {h}");
                }
                for all in any {
                    crate::say!(" *   {} for {what}", all.replace(' ', " and "));
                }
            }
            Say::Optional(..) => {}
        }
    }
}

/// The saved build environment, with the bzip2 that Portage needs too.
fn unpacked(env: &[u8]) -> Option<String> {
    let mut child =
        Command::new("bzip2").arg("-dc").stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn().ok()?;
    let mut stdin = child.stdin.take()?;
    let out = std::thread::scope(|s| {
        s.spawn(move || stdin.write_all(env));
        child.wait_with_output().ok()
    })?;
    out.status.success().then(|| String::from_utf8_lossy(&out.stdout).into_owned())
}

impl Scripts {
    /// `YOI_EBUILD` names the command (empty: never run scripts); else
    /// the one of yoi's own directory, or in PATH.
    pub fn detect() -> Scripts {
        let ebuild = match std::env::var_os("YOI_EBUILD") {
            Some(v) if v.is_empty() => None,
            Some(v) => Some(PathBuf::from(v)),
            None => Some(PathBuf::from(ENGINE)).filter(|p| p.is_file()).or_else(|| find_in_path("ebuild")),
        };
        Scripts { ebuild, hooks: Mutex::default(), initramfs: Mutex::default(), runner: Runner::default() }
    }

    /// Runs scripts with this command (tests, or a Portage outside PATH).
    pub fn with(ebuild: PathBuf) -> Scripts {
        Scripts { ebuild: Some(ebuild), hooks: Mutex::default(), initramfs: Mutex::default(), runner: Runner::default() }
    }

    /// Never runs anything (`--no-scripts`).
    pub fn none() -> Scripts {
        Scripts { ebuild: None, hooks: Mutex::default(), initramfs: Mutex::default(), runner: Runner::default() }
    }

    /// Starts Portage while the packages are fetched or read, if enough of
    /// them (these are their DEFINED_PHASES) have a script.
    pub fn prepare<'a>(&self, root: &Path, phases: impl Iterator<Item = &'a str>, wanted: &[&str]) {
        let with = phases.filter(|p| p.split(' ').any(|p| wanted.contains(&p))).count();
        if let Some(ebuild) = self.ebuild.as_ref().filter(|_| with >= 4) {
            self.runner.prepare(ebuild.clone(), root.into());
        }
    }

    /// Creates the group or user of a package of acct-group or acct-user, with
    /// the commands of its eclass; `image` gets the owner of the home. False
    /// if its scripts have to run: they do more, or there is one already.
    pub fn account(&self, root: &Path, env: Option<&[u8]>, image: &Path) -> io::Result<bool> {
        if self.ebuild.is_none() || root != Path::new("/") {
            return Ok(false);
        }
        let Some(a) = env.and_then(unpacked).and_then(|env| account(&env)) else { return Ok(false) };
        let known = |db: &str, key: &str| Command::new("getent").args([db, key]).stdout(Stdio::null()).status().map(|s| s.code());
        // 2: no such key; anything else is not ours to judge.
        if known(a.db, &a.name)? != Some(2) || a.home.as_ref().is_some_and(|h| !image.join(&h.0).is_dir()) {
            return Ok(false);
        }
        let mut cmd = command(Path::new(a.program), root);
        cmd.args(&a.args);
        if let Some((option, id)) = &a.id
            && known(a.db, id)? == Some(2)
        {
            cmd.args([*option, id.as_str()]);
        }
        let status = cmd.arg(&a.name).status()?;
        if !status.success() {
            return Err(io::Error::other(format!("{} {} failed ({status}), not installed", a.program, a.name)));
        }
        crate::say!(" * Added the system {} {}", if a.db == "group" { "group" } else { "user" }, a.name);
        if let Some((home, mode, group)) = &a.home {
            let home = image.join(home);
            let owner = format!("{}:{group}", a.name);
            let done = Command::new("chown").arg(&owner).arg(&home).status()?.success();
            if !done {
                return Err(io::Error::other(format!("chown {owner} {} failed", home.display())));
            }
            fs::set_permissions(&home, fs::Permissions::from_mode(*mode))?;
        }
        Ok(true)
    }

    /// What the package's preinst notes for its postinst, if it does nothing
    /// else: it need not run, `postinst` then does what it asks for.
    pub fn usual_preinst(&self, root: &Path, env: Option<&[u8]>, fresh: bool) -> Option<Usual> {
        let env = self.ebuild.as_ref().and(env).and_then(unpacked)?;
        usual(&env, "preinst", &root.to_string_lossy(), fresh)
    }

    fn note(&self, root: &Path, vdb_dir: &Path, found: Usual) {
        let files = fs::read(vdb_dir.join("CONTENTS")).unwrap_or_default();
        let files = String::from_utf8_lossy(&files);
        show(root, &found.says);
        self.hooks.lock().unwrap().extend(found.hooks.into_iter().filter(|h| files.contains(h.dir())));
    }

    /// The caches of the files it has: not every recipe asks for them.
    fn note_files(&self, root: &Path, vdb_dir: &Path) {
        if self.ebuild.is_some() {
            self.note(root, vdb_dir, Usual { hooks: GNOME.iter().copied().collect(), says: Vec::new() });
        }
    }

    /// Whether the script is one of the usual ones: noted, for `finish`.
    fn is_usual(&self, root: &Path, vdb_dir: &Path, phase: &str, fresh: bool) -> bool {
        let env = fs::read(vdb_dir.join("environment.bz2")).ok().filter(|_| self.ebuild.is_some());
        let Some(env) = env.and_then(|e| unpacked(&e)) else { return false };
        let found = usual(&env, phase, &root.to_string_lossy(), fresh);
        let known = found.is_some();
        if known || phase.ends_with("rm") {
            self.note(root, vdb_dir, found.unwrap_or_else(|| Usual { hooks: hooks_in(&env, phase), says: Vec::new() }));
        }
        known
    }

    /// Once, after the last package: what the usual scripts asked for. Also the
    /// packages whose initramfs could not be made.
    pub fn finish(&self, root: &Path) -> (Notes, Vec<String>) {
        let mut failed = Vec::new();
        let mut notes = self.runner.wait();
        let mut hooks = std::mem::take(&mut *self.hooks.lock().unwrap());
        if hooks.remove(&Hook::Env) {
            self.env_update(root, false, &mut notes);
        }
        // After env-update: their scripts use the PATH of the new packages.
        // Only in memory: after a power cut before this, the next update
        // installs these packages again (`world::Unfinished`).
        let mut held = std::mem::take(&mut *self.initramfs.lock().unwrap());
        held.sort_by_key(|h| h.0);
        let last = held.last().map(|h| h.0);
        for (i, (kind, vdb_dir, old)) in held.iter().enumerate() {
            // Never if only modules are left: not all of them make one.
            let later = *kind != Initramfs::Kernel && i + 1 < held.len() && last > Some(Initramfs::Module);
            let env = [(REPLACING, OsStr::new(old)), (LATER.0, OsStr::new(LATER.1))];
            if let Err(e) = self.call(root, vdb_dir, "postinst", if later { &env } else { &env[..1] }, false, &mut notes) {
                let cpv = vdb_dir.strip_prefix(root.join(crate::vdb::VDB)).unwrap_or(vdb_dir).display().to_string();
                notes.push(format!("{e}; yoi update installs {cpv} again until it works"));
                failed.push(cpv);
            }
        }
        if self.ebuild.is_some() {
            // What Portage leaves of each script.
            let _ = fs::remove_dir_all(root.join("var/tmp/portage"));
        }
        notes.extend(std::thread::scope(|s| {
            let all: Vec<_> = hooks.into_iter().map(|h| s.spawn(move || run_hook(h, root))).collect();
            all.into_iter().filter_map(|h| h.join().unwrap_or_else(|_| Err("a cache was not refreshed".into())).err()).collect::<Notes>()
        }));
        (notes, failed)
    }

    /// Until the postinsts so far are done: before files are replaced or
    /// removed that they may use.
    pub fn wait(&self, notes: &mut Notes) {
        notes.extend(self.runner.wait());
    }

    /// The package `cpv` changes: Portage must not go on with the old files.
    pub fn changed(&self, cpv: &str) {
        if ["sys-apps/portage-", "dev-lang/python-", "sys-libs/glibc-", "dev-libs/openssl-"].iter().any(|p| cpv.starts_with(p)) {
            self.runner.restart();
        }
    }

    /// Removes `dir` once the scripts so far, which may use it, are done.
    pub fn remove(&self, dir: PathBuf) {
        self.runner.remove(dir);
    }

    /// Runs `phase` of the package installed in `vdb_dir` if it defines
    /// it. A failure is noted, not fatal: the files are already in place.
    pub fn run(&self, root: &Path, vdb_dir: &Path, phase: &str, env: &[(&'static str, &OsStr)], notes: &mut Notes) {
        if phase == "postrm" {
            self.note_files(root, vdb_dir);
        }
        if let Err(e) = self.call(root, vdb_dir, phase, env, false, notes) {
            notes.push(e);
        }
    }

    /// pkg_postinst, after a preinst in `build` or one that is skipped.  The
    /// caller does not wait for it if the package replaces no `old` version.
    pub fn postinst(&self, root: &Path, vdb_dir: &Path, build: Option<&Path>, skipped: Option<Usual>, old: Option<&str>, notes: &mut Notes) {
        self.note_files(root, vdb_dir);
        if let Some(found) = skipped {
            self.note(root, vdb_dir, found);
        }
        if defines(vdb_dir, "postinst") && self.is_usual(root, vdb_dir, "postinst", old.is_none()) {
            return;
        }
        if let Some(kind) = self.initramfs(vdb_dir) {
            self.initramfs.lock().unwrap().push((kind, vdb_dir.into(), old.unwrap_or_default().into()));
            return;
        }
        // The same build dir: some scripts keep files in ${T} between.
        let replacing = (REPLACING, OsStr::new(old.unwrap_or_default()));
        let env: Vec<_> = build.map(|b| ("PORTAGE_TMPDIR", b.as_os_str())).into_iter().chain([replacing]).collect();
        if let Err(e) = self.call(root, vdb_dir, "postinst", &env, old.is_none(), notes) {
            notes.push(e);
        }
    }

    /// Whether the postinst makes an initramfs, which takes up to a minute: one
    /// is enough for a kernel, its modules and the firmware (C86).
    fn initramfs(&self, vdb_dir: &Path) -> Option<Initramfs> {
        self.ebuild.as_ref()?;
        let inherited = fs::read_to_string(vdb_dir.join("INHERITED")).ok()?;
        if !inherited.split_whitespace().any(|e| e == "dist-kernel-utils") {
            return None;
        }
        let env = unpacked(&fs::read(vdb_dir.join("environment.bz2")).ok()?)?;
        if env.contains("\nkernel-install_install_all ()") {
            return Some(Initramfs::Kernel);
        }
        let r = Reader { env: &env, root: "", fresh: false, depth: 0, functions: Vec::new(), found: Usual::default() };
        let used = |flag: &str| r.holds(&format!("use {flag}")) == Some(true);
        let script = env.lines().skip_while(|l| l.trim_end() != "pkg_postinst ()").take_while(|l| *l != "}");
        let all = script.into_iter().any(|l| l.contains("dist-kernel_reinstall_initramfs ") && l.contains(" --all"));
        match (used("dist-kernel"), all) {
            (true, false) => Some(Initramfs::Module),
            (true, true) if used("initramfs") => Some(Initramfs::All),
            _ => None,
        }
    }

    /// pkg_preinst on the unpacked `image` before it is merged, as Portage
    /// does: its build dir, under `tmp`, gets `image` as `${D}`. An error if
    /// the script fails: that is how a package refuses to be installed.
    pub fn preinst(&self, root: &Path, vdb_dir: &Path, image: &Path, tmp: &Path, old: Option<&str>, notes: &mut Notes) -> io::Result<()> {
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
        let env = [("PORTAGE_TMPDIR", tmp.as_os_str()), (REPLACING, OsStr::new(old.unwrap_or_default()))];
        self.call(root, vdb_dir, "preinst", &env, false, notes)
            .map_err(|e| io::Error::other(format!("{e}, not installed")))
    }

    /// `Err`: the script ran and failed.
    fn call(&self, root: &Path, vdb_dir: &Path, phase: &str, env: &[(&'static str, &OsStr)], later: bool, notes: &mut Notes) -> Result<(), String> {
        if !defines(vdb_dir, phase) {
            return Ok(());
        }
        if phase.ends_with("rm") && self.is_usual(root, vdb_dir, phase, false) {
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
        let job = Job {
            program: ebuild.clone(),
            args: vec![file.into(), phase.into()],
            env: env.iter().map(|(k, v)| (*k, v.to_os_string())).collect(),
            root: root.into(),
            quiet: false,
        };
        if later {
            self.runner.later(job, format!("{cpv}: pkg_{phase}"));
            return Ok(());
        }
        match self.runner.run(job) {
            Ok(s) if s.success() => return Ok(()),
            Ok(s) => return Err(format!("{cpv}: pkg_{phase} failed ({s})")),
            Err(e) => notes.push(format!("{cpv}: pkg_{phase} not run ({}: {e})", ebuild.display())),
        }
        Ok(())
    }

    /// The first setup some packages have (`pkg_config`: the database of
    /// mariadb): on the terminal, as it may ask questions.
    pub fn configure(&self, root: &Path, vdb_dir: &Path) -> Result<(), String> {
        let ebuild = self.ebuild.as_ref().ok_or("the engine that runs the scripts is missing (sys-apps/portage)")?;
        let pf = vdb_dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        match engine(ebuild, root).arg(vdb_dir.join(format!("{pf}.ebuild"))).arg("config").status() {
            Ok(s) if s.success() => Ok(()),
            Ok(s) => Err(format!("the setup of {pf} failed ({s})")),
            Err(e) => Err(format!("{}: {e}", ebuild.display())),
        }
    }

    /// Portage's `env-update`, next to its `ebuild` or in PATH: /etc/env.d
    /// goes into /etc/profile.env and /etc/ld.so.conf.
    pub fn env_update(&self, root: &Path, later: bool, notes: &mut Notes) {
        const FAILED: &str = "/etc/env.d changed: run env-update";
        let tool = self.ebuild.as_ref().and_then(|e| {
            Some(e.with_file_name("env-update")).filter(|p| p.is_file()).or_else(|| find_in_path("env-update"))
        });
        let Some(program) = tool else { return notes.push(FAILED.into()) };
        let job = Job { program, args: Vec::new(), env: Vec::new(), root: root.into(), quiet: true };
        if later {
            self.runner.later(job, format!("{FAILED}: it"));
        } else if !self.runner.run(job).is_ok_and(|s| s.success()) {
            notes.push(FAILED.into());
        }
    }

    /// `env_update` once, by `finish`.
    pub fn env_removed(&self) {
        self.hooks.lock().unwrap().insert(Hook::Env);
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
        Hook::Env | Hook::Fonts | Hook::Udev => Ok(()),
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
    let mut cmd = engine(program, root);
    // A background process group may not read from the terminal.
    cmd.process_group(0).stdin(Stdio::null());
    cmd
}

fn engine(program: &Path, root: &Path) -> Command {
    let mut root_s = root.to_string_lossy().into_owned();
    if !root_s.ends_with('/') {
        root_s.push('/');
    }
    let mut cmd = Command::new(program);
    if Path::new(ENGINE_CONFIG).is_dir() {
        cmd.env("PORTAGE_CONFIGROOT", ENGINE_CONFIG);
    }
    cmd.env("ROOT", root_s);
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
        let env = "declare -x IUSE=\"gtk qt\"\ndeclare -x USE=\"abi gtk\"";
        let read = |body: &str, before: &str| {
            usual(&format!("{before}\npkg_postinst () \n{{ \n{body}\n}}\npkg_postrm () \n{{ \n    :\n}}\n"), "postinst", "/", true)
        };
        let hooks = |body: &str, before: &str| read(body, before).map(|u| u.hooks);
        let set = |h: &[Hook]| Some(h.iter().copied().collect::<BTreeSet<_>>());
        assert_eq!(hooks("    xdg_pkg_postinst \"$@\"", ""), set(XDG));
        assert_eq!(hooks("    xdg_icon_cache_update;\n    udev_reload", ""), set(&[Hook::Icons, Hook::Udev]));
        assert_eq!(hooks("    multilib_foreach_abi xdg_icon_cache_update", ""), set(&[Hook::Icons]));
        assert_eq!(hooks("    optfeature \"x\" app-admin/sudo;\n    udev_reload", ""), set(&[Hook::Udev]));
        // The script of an eclass that only calls others; not one that calls itself.
        let eclass = |l: &str| format!("a-r2_pkg_postinst () \n{{ \n    debug-print-function ${{FUNCNAME}} \"$@\";\n    {l}\n}}");
        assert_eq!(hooks("    a-r2_pkg_postinst \"$@\"", &eclass("xdg_pkg_postinst")), set(XDG));
        for l in ["x", "a-r2_pkg_postinst", "b_pkg_postinst"] {
            assert_eq!(hooks("    a-r2_pkg_postinst \"$@\"", &eclass(l)), None, "{l}");
        }
        // One line more, and it is Portage's.
        assert_eq!(hooks("    xdg_pkg_postinst;\n    ldconfig", ""), None);
        assert_eq!(hooks("    xorg-3_pkg_postinst \"$@\"", "declare -- PN=\"libX11\""), set(&[]));
        assert_eq!(hooks("    xorg-3_pkg_postinst \"$@\"", "declare -- FONT=\"yes\""), None);
        assert_eq!(usual("nothing here", "postinst", "/", true), None);
        assert_eq!(usual("pkg_postinst () \n{ \n    xdg_pkg_postinst", "postinst", "/", true), None, "cut short");
        // USE flags.
        assert_eq!(hooks("    use gtk && xdg_icon_cache_update", env), set(&[Hook::Icons]));
        assert_eq!(hooks("    use qt && anything --at \"$all\"", env), set(&[]));
        assert_eq!(hooks("    use gtk && anything", env), None);
        assert_eq!(hooks("    use qt && a || b", env), None);
        assert_eq!(hooks("    use gtk && udev_reload", ""), None, "USE unknown");
        let block = "    if ! use gtk && has_version x; then\n        rm -rf /;\n    else\n        udev_reload;\n    fi";
        assert_eq!(hooks(block, env), set(&[Hook::Udev]));
        assert_eq!(hooks(&block.replace("! use", "use"), env), None);
        // Installed packages: not known better than by name.
        let there = |atom: &str| hooks(&format!("if has_version {atom}; then\nx;\nfi"), "declare -- PN=\"q\"");
        assert_eq!(there("\">=nowhere/${PN}-4[gui]\""), set(&[]));
        assert_eq!(there("x"), None);
        assert_eq!(there("$(x)"), None);
        assert_eq!(hooks("    if use qt; then\n        if a; then\n            b;\n        fi;\n    fi", env), set(&[]));
        assert_eq!(hooks("    for x in 1;\n    do\n        udev_reload;\n    done", env), None);
        // Messages: only those without expansions.
        let says = read("    elog \"It's \\\"new\\\"\";\n    optfeature \"a b\" c/d \"e/f g/h\"", "").unwrap().says;
        assert_eq!(says, [Say::Text("It's \"new\"".into()), Say::Optional("a b".into(), vec!["c/d".into(), "e/f g/h".into()])]);
        let vars = "declare -- SLOT=\"5\"\ndeclare -- ODD=\"a\\\"b\"";
        let text = |body, before| read(body, before).map(|u| u.says);
        assert_eq!(text("    elog \"${EROOT}/etc/x${SLOT} \\n\"", vars), Some(vec![Say::Text("/etc/x5 \\n".into())]));
        for body in ["elog \"${ODD}\"", "elog \"${NONE}\"", "elog \"${SLOT:-1}\"", "elog ${SLOT}", "elog \"$(ls)\"", "elog \"${T}\""] {
            assert_eq!(text(body, vars), None, "{body}");
        }
        // Nothing replaced, and functions of the script.
        let body = "local v;\nfor v in ${REPLACING_VERSIONS};\ndo\nif x; then\nrm y;\nfi;\ndone;\nif ver_replacing -lt 2; then\nz;\nfi;\nudev_reload";
        assert_eq!(hooks(body, ""), set(&[Hook::Udev]));
        let old = format!("pkg_postinst () \n{{ \n{body}\n}}\n");
        assert_eq!(usual(&old, "postinst", "/", false), None);
        let body = "function f () \n{ \ngnome2_giomodule_cache_update || die \"no (${ABI})\"\n};\nmultilib_foreach_abi f";
        assert_eq!(hooks(body, ""), set(&[Hook::Gio]));
        assert_eq!(hooks(&body.replace("gnome2_gio", "gio"), ""), None);
        assert_eq!(hooks("if [[ -n \"${ROOT}\" ]]; then\nx;\nelse\nudev_reload;\nfi", ""), set(&[Hook::Udev]));
        assert_eq!(hooks("    elog one > /etc/passwd", ""), None);
        let odd = "pkg_postrm () \n{ \n    rm x;\n    use gui && xdg_icon_cache_update\n}\nf () \n{ \n    udev_reload\n}\n";
        assert_eq!(Some(hooks_in(odd, "postrm")), set(&[Hook::Icons]));
    }

    #[test]
    fn users_and_groups() {
        let call = |kind: &str, phase: &str| format!("pkg_{phase} () \n{{ \n    acct-{kind}_pkg_{phase} \"$@\"\n}}\n");
        let group = format!("declare -- ACCT_GROUP_NAME=\"seat\"\ndeclare -- _ACCT_GROUP_ID=\"-1\"\n{}", call("group", "preinst"));
        let a = account(&group).unwrap();
        assert_eq!((a.program, a.name.as_str(), a.args, a.id), ("groupadd", "seat", vec!["--system".to_string()], None));
        assert_eq!(account(&(group.clone() + &call("group", "postinst"))), None);
        let user = "declare -- ACCT_USER_NAME=\"greetd\"\ndeclare -- _ACCT_USER_ID=\"396\"\ndeclare -- _ACCT_USER_GROUPS=\"greetd video tty\"\n\
                    declare -- _ACCT_USER_HOME=\"/var/lib/greetd\"\ndeclare -- _ACCT_USER_HOME_OWNER=\"\"\ndeclare -- _ACCT_USER_HOME_PERMS=\"0755\"\n\
                    declare -- _ACCT_USER_COMMENT=\"User for x\"\ndeclare -- _ACCT_USER_SHELL=\"/sbin/nologin\"\n";
        let user = user.to_string() + &call("user", "preinst") + &call("user", "postinst");
        let a = account(&user).unwrap();
        assert_eq!(a.args.join(" "), "--system --no-create-home --no-user-group --comment User for x --home-dir /var/lib/greetd --shell /sbin/nologin --gid greetd --groups video,tty");
        assert_eq!((a.id, a.home), (Some(("--uid", "396".into())), Some(("var/lib/greetd".into(), 0o755, "greetd".into()))));
        assert_eq!(account(&user.replace("\"/dev", "\"").replace("/var/lib/greetd", "/dev/null")).unwrap().home, None);
        // Anything out of the ordinary is Portage's.
        for (from, to) in [("OWNER=\"\"", "OWNER=\"root:root\""), ("acct-user_pkg_preinst", "x; acct-user_pkg_preinst"), ("0755", ""), ("\"greetd\"", "\"$(x)\"")] {
            assert_eq!(account(&user.replace(from, to)), None, "{to}");
        }
    }

    /// libgnomekbd has schemas and no script; pacman's hooks go by the files too.
    #[test]
    fn caches_of_a_package_without_scripts() {
        let root = std::env::temp_dir().join(format!("yoi-files-{}", std::process::id()));
        fs::create_dir_all(&root).unwrap();
        fs::write(root.join("CONTENTS"), "obj /usr/share/glib-2.0/schemas/x.gschema.xml 0 0\n").unwrap();
        for phase in ["postinst", "postrm"] {
            let (scripts, notes) = (Scripts::with("ebuild".into()), &mut Notes::new());
            match phase {
                "postinst" => scripts.postinst(&root, &root, None, None, None, notes),
                _ => scripts.run(&root, &root, phase, &[], notes),
            }
            assert_eq!(*scripts.hooks.lock().unwrap(), BTreeSet::from([Hook::Schemas]), "{phase}");
        }
        fs::remove_dir_all(&root).unwrap();
    }

    #[test]
    fn installed_packages() {
        let root = std::env::temp_dir().join(format!("yoi-installed-{}", std::process::id()));
        fs::create_dir_all(root.join("var/db/pkg/a/foo-bar-1.2")).unwrap();
        let has = |a| installed(&root, a);
        assert!(has("a/foo-bar") && has("a/foo-bar[x,y]") && has("a/foo-bar:0"));
        assert!(!has("a/foo") && !has("b/foo-bar") && !has("nonsense"));
        fs::remove_dir_all(&root).unwrap();
    }
}
