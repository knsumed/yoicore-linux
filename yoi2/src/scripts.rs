// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Package install scripts (pkg_preinst, pkg_postinst, pkg_prerm,
//! pkg_postrm), run by Portage's `ebuild` command on the installed package's
//! vdb entry (C50), and Portage's `env-update`.
//!
//! yoi does not run bash itself: Portage already knows how to load the
//! saved build environment (environment.bz2) and call a phase.

use crate::merge::Notes;
use std::ffi::OsStr;
use std::fs;
use std::io;
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

/// Who runs the scripts: Portage's `ebuild` command, or nobody.
pub struct Scripts {
    ebuild: Option<PathBuf>,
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
        Scripts { ebuild }
    }

    /// Runs scripts with this command (tests, or a Portage outside PATH).
    pub fn with(ebuild: PathBuf) -> Scripts {
        Scripts { ebuild: Some(ebuild) }
    }

    /// Never runs anything (`--no-scripts`).
    pub fn none() -> Scripts {
        Scripts { ebuild: None }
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
