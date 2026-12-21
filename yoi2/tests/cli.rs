// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! End to end: a binhost in a directory, a root in another, and the `yoi`
//! binary driving refresh, search, install, update and remove.

use sha2::Digest;
use std::fs;
use std::path::PathBuf;
use std::process::Command;
use yoi2::gpkg::build;
use yoi2::verify::testkey;

struct World {
    dir: PathBuf,
    entries: Vec<String>,
}

impl World {
    fn new(name: &str) -> World {
        let dir = std::env::temp_dir().join(format!("yoi2-cli-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(dir.join("binhost")).unwrap();
        fs::create_dir_all(dir.join("root")).unwrap();
        World { dir, entries: Vec::new() }
    }

    fn root(&self) -> PathBuf {
        self.dir.join("root")
    }

    fn publish(&mut self, cpv: &str, rdepend: &str, desc: &str, files: &[(&str, Option<&str>, u32)]) {
        self.publish_signed(cpv, rdepend, desc, files, &|m| m.to_vec())
    }

    fn publish_signed(
        &mut self,
        cpv: &str,
        rdepend: &str,
        desc: &str,
        files: &[(&str, Option<&str>, u32)],
        sign: &dyn Fn(&[u8]) -> Vec<u8>,
    ) {
        let (cat, pf) = cpv.split_once('/').unwrap();
        let flat = format!("{cat}__{pf}-1.gpkg.tar");
        let path = self.dir.join("binhost").join(&flat);
        build::gpkg_signed(
            &path,
            pf,
            &[
                ("CATEGORY", &format!("{cat}\n")),
                ("PF", &format!("{pf}\n")),
                ("SLOT", "0\n"),
                ("RDEPEND", &format!("{rdepend}\n")),
                ("DESCRIPTION", &format!("{desc}\n")),
            ],
            files,
            sign,
        );
        let data = fs::read(&path).unwrap();
        let sha: String = sha2::Sha512::digest(&data).iter().map(|b| format!("{b:02x}")).collect();
        self.entries.push(format!(
            "BUILD_ID: 1\nCPV: {cpv}\nDESC: {desc}\nPATH: {flat}\nRDEPEND: {rdepend}\nSHA512: {sha}\nSIZE: {}\nSLOT: 0\n",
            data.len()
        ));
        let index = format!("ARCH: amd64\nREPO: yoicore\nVERSION: 0\n\n{}", self.entries.join("\n"));
        fs::write(self.dir.join("binhost/Packages"), index).unwrap();
    }

    fn yoi(&self, args: &[&str]) -> (bool, String) {
        let out = Command::new(env!("CARGO_BIN_EXE_yoi"))
            .arg("--root")
            .arg(self.root())
            .arg("--yes")
            .args(args)
            .env("YOI_BINHOST", format!("file://{}", self.dir.join("binhost").display()))
            .output()
            .unwrap();
        let text = String::from_utf8_lossy(&out.stdout).into_owned()
            + &String::from_utf8_lossy(&out.stderr);
        (out.status.success(), text)
    }

    fn ok(&self, args: &[&str]) -> String {
        let (ok, text) = self.yoi(args);
        assert!(ok, "yoi {args:?} failed:\n{text}");
        text
    }

    fn file(&self, rel: &str) -> Option<String> {
        fs::read_to_string(self.root().join(rel)).ok()
    }
}

impl Drop for World {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.dir);
    }
}

const D: Option<&str> = None;

#[test]
fn several_binhosts() {
    // The binhost is split over several releases (C54): a package and its
    // dependency in two of them.
    let mut w = World::new("shards");
    w.publish("dev-libs/libgreet-1", "", "Greeting library",
        &[("usr", D, 0), ("usr/lib64", D, 0), ("usr/lib64/libgreet.so.1", Some("lib1"), 0o755)]);
    w.publish("app-misc/hello-1", "dev-libs/libgreet", "Says hello",
        &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/hello", Some("hello 1"), 0o755)]);
    let (one, two) = (w.dir.join("binhost"), w.dir.join("binhost2"));
    fs::create_dir_all(&two).unwrap();
    let index = fs::read_to_string(one.join("Packages")).unwrap();
    let blocks: Vec<&str> = index.split("\n\n").collect();
    fs::write(one.join("Packages"), format!("{}\n\n{}", blocks[0], blocks[1])).unwrap();
    fs::write(two.join("Packages"), format!("{}\n\n{}", blocks[0], blocks[2])).unwrap();
    fs::rename(one.join("app-misc__hello-1-1.gpkg.tar"), two.join("app-misc__hello-1-1.gpkg.tar")).unwrap();
    let run = |args: &[&str]| {
        let out = Command::new(env!("CARGO_BIN_EXE_yoi"))
            .arg("--root").arg(w.root()).arg("--yes").args(args)
            .env("YOI_BINHOST", format!("file://{} file://{}/", one.display(), two.display()))
            .output().unwrap();
        assert!(out.status.success(), "{}", String::from_utf8_lossy(&out.stderr));
        String::from_utf8_lossy(&out.stdout).into_owned()
    };
    assert!(run(&["refresh"]).contains("2 packages"));
    run(&["install", "hello"]);
    assert_eq!(w.file("usr/bin/hello").as_deref(), Some("hello 1"));
    assert_eq!(w.file("usr/lib64/libgreet.so.1").as_deref(), Some("lib1"));
}

#[test]
fn full_cycle() {
    let mut w = World::new("cycle");
    w.publish("dev-libs/libgreet-1", "", "Greeting library",
        &[("usr", D, 0), ("usr/lib64", D, 0), ("usr/lib64/libgreet.so.1", Some("lib1"), 0o755)]);
    w.publish("app-misc/hello-1", "dev-libs/libgreet", "Says hello",
        &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/hello", Some("hello 1"), 0o755)]);

    let (ok, text) = w.yoi(&["install", "hello"]);
    assert!(!ok && text.contains("run `yoi refresh`"), "{text}");
    assert!(w.ok(&["refresh"]).contains("2 packages"));
    let found = w.ok(&["search", "GREET"]);
    assert!(found.contains("dev-libs/libgreet 1") && !found.contains("hello"), "{found}");

    let dry = w.ok(&["--dry-run", "install", "hello"]);
    assert!(dry.contains("Packages (2)") && w.file("usr/bin/hello").is_none(), "{dry}");
    let text = w.ok(&["install", "hello"]);
    assert!(text.find("libgreet-1").unwrap() < text.find("installing app-misc/hello-1").unwrap());
    assert_eq!(w.file("usr/bin/hello").as_deref(), Some("hello 1"));
    assert_eq!(w.file("usr/lib64/libgreet.so.1").as_deref(), Some("lib1"));
    assert_eq!(w.ok(&["list"]), "app-misc/hello 1\ndev-libs/libgreet 1\n");
    assert!(w.ok(&["install", "hello"]).contains("app-misc/hello-1 is up to date"));
    assert!(w.ok(&["search", "hello"]).contains("[installed]"));
    assert!(w.ok(&["info", "hello"]).contains("Installed   : 1"));

    w.publish("app-misc/hello-2", "dev-libs/libgreet", "Says hello",
        &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/hello", Some("hello 2"), 0o755)]);
    let text = w.ok(&["update"]);
    assert!(text.contains("app-misc/hello-2  (was 1)"), "{text}");
    assert_eq!(w.file("usr/bin/hello").as_deref(), Some("hello 2"));
    assert!(w.ok(&["update"]).contains("everything is up to date"));

    let (ok, text) = w.yoi(&["remove", "libgreet"]);
    assert!(!ok && text.contains("app-misc/hello-2 needs dev-libs/libgreet"), "{text}");
    w.ok(&["remove", "hello", "libgreet"]);
    assert_eq!(w.ok(&["list"]), "");
    assert!(w.file("usr/bin/hello").is_none() && !w.root().join("usr/bin").exists());

    let (ok, text) = w.yoi(&["install", "nothing-here"]);
    assert!(!ok && text.contains("not in the repository"), "{text}");
}

#[test]
fn signed_binhost() {
    let mut w = World::new("signed");
    let root = w.root();
    fs::create_dir_all(root.join("etc/portage/binrepos.conf")).unwrap();
    fs::write(
        root.join("etc/portage/binrepos.conf/yoicore.conf"),
        format!("[yoicore]\nsync-uri = file://{}\nverify-signature = true\n",
            w.dir.join("binhost").display()),
    )
    .unwrap();
    let key = testkey::generate("yoiCore test <test@yoicore.invalid>");
    let keyring = w.dir.join("keyring.asc");
    fs::write(&keyring, testkey::armored_public(&key)).unwrap();
    let run = |args: &[&str], with_key: bool| {
        let mut c = Command::new(env!("CARGO_BIN_EXE_yoi"));
        c.arg("--root").arg(&root).arg("--yes").args(args).env_remove("YOI_BINHOST");
        if with_key {
            c.env("YOI_KEYRING", &keyring);
        } else {
            c.env_remove("YOI_KEYRING");
        }
        let out = c.output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stderr).into_owned())
    };

    // Unsigned package: refused, nothing installed; accepted with --unverified.
    w.publish("app-misc/plain-1", "", "Unsigned", &[("usr", D, 0), ("usr/plain", Some("p"), 0o644)]);
    assert!(run(&["refresh"], true).0);
    let (ok, err) = run(&["install", "plain"], false);
    assert!(!ok && err.contains("openpgp-keys-yoicore"), "{err}");
    let (ok, err) = run(&["install", "plain"], true);
    assert!(!ok && err.contains("Manifest") && err.contains("nothing installed"), "{err}");
    assert!(w.file("usr/plain").is_none());
    assert!(run(&["--unverified", "install", "plain"], false).0);
    assert!(w.file("usr/plain").is_some());

    // Signed package: installed.
    w.publish_signed("app-misc/signed-1", "", "Signed", &[("usr", D, 0), ("usr/signed", Some("s"), 0o644)],
        &|m| testkey::clearsign(&key, m));
    assert!(run(&["refresh"], true).0);
    let (ok, err) = run(&["install", "signed"], true);
    assert!(ok, "{err}");
    assert_eq!(w.file("usr/signed").as_deref(), Some("s"));
}
