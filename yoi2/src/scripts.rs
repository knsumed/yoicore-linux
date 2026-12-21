// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Package install scripts (pkg_postinst, pkg_prerm, pkg_postrm), run by
//! Portage's `ebuild` command on the installed package's vdb entry (C50).
//!
//! yoi does not run bash itself: Portage already knows how to load the
//! saved build environment (environment.bz2) and call a phase. preinst is
//! not run: it works on the package image before the merge, which only
//! Portage's own merge sets up.

use crate::merge::Notes;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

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
    pub fn run(&self, root: &Path, vdb_dir: &Path, phase: &str, notes: &mut Notes) {
        self.run_in(root, vdb_dir, phase, None, notes);
    }

    /// pkg_preinst on the unpacked `image` before it is merged, as Portage
    /// does: its build dir, under `tmp`, gets `image` as `${D}`.
    pub fn preinst(&self, root: &Path, vdb_dir: &Path, image: &Path, tmp: &Path, notes: &mut Notes) {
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
            return;
        }
        self.run_in(root, vdb_dir, "preinst", Some(tmp), notes);
    }

    fn run_in(&self, root: &Path, vdb_dir: &Path, phase: &str, tmp: Option<&Path>, notes: &mut Notes) {
        if !defines(vdb_dir, phase) {
            return;
        }
        let pf = vdb_dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        let cpv = format!(
            "{}/{pf}",
            vdb_dir.parent().and_then(Path::file_name).map(|n| n.to_string_lossy()).unwrap_or_default()
        );
        let Some(ebuild) = &self.ebuild else {
            notes.push(format!("{cpv}: pkg_{phase} not run (no Portage `ebuild` command)"));
            return;
        };
        let file = vdb_dir.join(format!("{pf}.ebuild"));
        if !file.is_file() {
            notes.push(format!("{cpv}: pkg_{phase} not run ({pf}.ebuild missing from the package)"));
            return;
        }
        let mut root_s = root.to_string_lossy().into_owned();
        if !root_s.ends_with('/') {
            root_s.push('/');
        }
        let mut cmd = Command::new(ebuild);
        cmd.arg(&file).arg(phase).env("ROOT", &root_s);
        if let Some(t) = tmp {
            cmd.env("PORTAGE_TMPDIR", t);
        }
        let status = cmd.status();
        match status {
            Ok(s) if s.success() => {}
            Ok(s) => notes.push(format!("{cpv}: pkg_{phase} failed ({s})")),
            Err(e) => notes.push(format!("{cpv}: pkg_{phase} not run ({}: {e})", ebuild.display())),
        }
    }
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
