// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! End to end: a binhost in a directory, a root in another, and the `yoi`
//! binary driving refresh, search, install, update and remove.

use sha2::Digest;
use std::fs;
use std::io::Write;
use std::os::unix::fs::PermissionsExt;
use std::path::PathBuf;
use std::process::{Command, Stdio};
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
        self.publish_as(cpv, &format!("RDEPEND: {rdepend}\nDESCRIPTION: {desc}\nSLOT: 0"), files, sign)
    }

    /// `fields`: `KEY: value` lines for the package and the index.
    fn publish_as(&mut self, cpv: &str, fields: &str, files: &[(&str, Option<&str>, u32)], sign: &dyn Fn(&[u8]) -> Vec<u8>) {
        let (cat, pf) = cpv.split_once('/').unwrap();
        let flat = format!("{cat}__{pf}-1.gpkg.tar");
        let path = self.dir.join("binhost").join(&flat);
        let mut meta = vec![("CATEGORY", format!("{cat}\n")), ("PF", format!("{pf}\n"))];
        meta.extend(fields.lines().filter_map(|l| l.split_once(": ")).map(|(k, v)| (k, format!("{v}\n"))));
        build::gpkg_signed(
            &path,
            pf,
            &meta.iter().map(|(k, v)| (*k, v.as_str())).collect::<Vec<_>>(),
            files,
            sign,
        );
        let data = fs::read(&path).unwrap();
        let sha: String = sha2::Sha512::digest(&data).iter().map(|b| format!("{b:02x}")).collect();
        self.entries.push(format!(
            "BUILD_ID: 1\nCPV: {cpv}\nPATH: {flat}\nSHA512: {sha}\nSIZE: {}\n{}\n",
            data.len(),
            fields.replace("DESCRIPTION: ", "DESC: ")
        ));
        let index = format!("ARCH: amd64\nREPO: yoicore\nVERSION: 0\n\n{}", self.entries.join("\n"));
        fs::write(self.dir.join("binhost/Packages"), index).unwrap();
    }

    fn yoi(&self, args: &[&str]) -> (bool, String) {
        let out = Command::new(env!("CARGO_BIN_EXE_yoi"))
            .arg("--root")
            .arg(self.root())
            .args(["--yes", "--unverified"])
            .args(args)
            .env("YOI_BINHOST", format!("file://{}", self.dir.join("binhost").display()))
            .output()
            .unwrap();
        let text = String::from_utf8_lossy(&out.stdout).into_owned()
            + &String::from_utf8_lossy(&out.stderr);
        (out.status.success(), text)
    }

    /// On a terminal, without --yes.
    fn terminal(&self, answers: &str, args: &str) -> String {
        let cmd = format!("{} --unverified --root {} {args}", env!("CARGO_BIN_EXE_yoi"), self.root().display());
        let mut child = Command::new("script").args(["-qec", &cmd, "/dev/null"])
            .env("YOI_BINHOST", format!("file://{}", self.dir.join("binhost").display()))
            .stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().unwrap();
        child.stdin.take().unwrap().write_all(answers.as_bytes()).unwrap();
        String::from_utf8_lossy(&child.wait_with_output().unwrap().stdout).replace("\r\n", "\n")
    }

    /// With these lines as the script of every phase ($2) of a package ($1).
    fn scripted(&self, script: &str, args: &[&str]) -> (bool, String) {
        let engine = self.dir.join("engine");
        fs::write(&engine, format!("#!/bin/sh\n{script}\n")).unwrap();
        fs::set_permissions(&engine, fs::Permissions::from_mode(0o755)).unwrap();
        let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(self.root()).args(["--yes", "--unverified"]).args(args)
            .env("YOI_BINHOST", format!("file://{}", self.dir.join("binhost").display())).env("YOI_EBUILD", &engine)
            .env("PATH", format!("{}:{}", self.dir.join("bin").display(), std::env::var("PATH").unwrap())).output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stdout).into_owned() + &String::from_utf8_lossy(&out.stderr))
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
            .arg("--root").arg(w.root()).args(["--yes", "--unverified"]).args(args)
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

    let (ok, text) = w.yoi(&["--dry-run", "install", "hello"]);
    assert!(!ok && text.contains("run `sudo yoi refresh`"), "{text}");
    assert!(w.ok(&["refresh"]).contains("2 packages"));
    let found = w.ok(&["search", "GREET"]);
    assert!(found.contains("dev-libs/libgreet 1") && !found.contains("hello"), "{found}");

    let dry = w.ok(&["--dry-run", "install", "hello"]);
    assert!(dry.contains("Packages (2)") && w.file("usr/bin/hello").is_none(), "{dry}");
    // The list of an older yoi.
    fs::write(w.root().join("var/cache/yoi/index.bin"), "YOI2IX01").unwrap();
    let text = w.ok(&["install", "hello"]);
    assert!(text.find("libgreet-1").unwrap() < text.find("installing app-misc/hello-1").unwrap());
    assert_eq!(w.file("usr/bin/hello").as_deref(), Some("hello 1"));
    assert_eq!(w.file("usr/lib64/libgreet.so.1").as_deref(), Some("lib1"));
    assert_eq!(w.ok(&["list"]), "app-misc/hello 1\ndev-libs/libgreet 1\n");
    // On a terminal, also the counts.
    let cmd = format!("{} --root {} list", env!("CARGO_BIN_EXE_yoi"), w.root().display());
    let seen = std::process::Command::new("script").args(["-qec", &cmd, "/dev/null"]).output().unwrap().stdout;
    let seen = String::from_utf8_lossy(&seen);
    assert!(seen.contains("2 packages installed") && seen.contains("2 packages on GitHub"), "{seen}");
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
    fs::create_dir_all(root.join("etc/yoi/binrepos.conf")).unwrap();
    fs::write(
        root.join("etc/yoi/binrepos.conf/yoicore.conf"),
        format!("[yoicore]\nsync-uri = file://{}\nverify-signature = true\n",
            w.dir.join("binhost").display()),
    )
    .unwrap();
    let key = testkey::generate("yoiCore test <test@yoicore.invalid>");
    let keyring = w.dir.join("keyring.asc");
    fs::write(&keyring, testkey::armored_public(&key)).unwrap();
    let index = w.dir.join("binhost/Packages");
    let sign_list = || {
        let text = fs::read_to_string(&index).unwrap().replace("VERSION: 0", "TIMESTAMP: 1\nVERSION: 0\nYOI_RELEASE: binhost");
        fs::write(&index, &text).unwrap();
        fs::write(index.with_extension("asc"), testkey::detached(&key, text.as_bytes())).unwrap();
    };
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
    sign_list();
    assert!(run(&["refresh"], true).0);
    let (ok, err) = run(&["install", "plain"], false);
    assert!(!ok && err.contains("openpgp-keys-yoicore"), "{err}");
    let (ok, err) = run(&["install", "plain"], true);
    assert!(!ok);
    assert_eq!(err, "error: nothing was installed, because app-misc/plain-1 is not signed\n");
    assert!(w.file("usr/plain").is_none());
    // Another mirror does not turn the check off.
    let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(&root).args(["--yes", "install", "plain"])
        .env("YOI_BINHOST", format!("file://{}", w.dir.join("binhost").display())).env("YOI_KEYRING", &keyring)
        .output().unwrap();
    assert!(!out.status.success() && w.file("usr/plain").is_none());
    assert!(run(&["--unverified", "install", "plain"], false).0);
    assert!(w.file("usr/plain").is_some());

    // Signed package: installed.
    w.publish_signed("app-misc/signed-1", "", "Signed", &[("usr", D, 0), ("usr/signed", Some("s"), 0o644)],
        &|m| testkey::clearsign(&key, m));
    sign_list();
    assert!(run(&["refresh"], true).0);
    let (ok, err) = run(&["install", "signed"], true);
    assert!(ok, "{err}");
    assert_eq!(w.file("usr/signed").as_deref(), Some("s"));

    // Signed after its publication (C73): a new name, in the same list. One
    // bad package stops the good ones that come with it.
    let bin = w.dir.join("binhost");
    w.publish_signed("app-misc/late-1", "", "", &[("late", Some("l"), 0o644)], &|m| testkey::clearsign(&key, m));
    let other = testkey::generate("Someone else");
    w.publish_signed("app-misc/foreign-1", "", "", &[("foreign", Some("f"), 0o644)], &|m| testkey::clearsign(&other, m));
    fs::rename(bin.join("app-misc__late-1-1.gpkg.tar"), bin.join("app-misc__late-1-1.signed.gpkg.tar")).unwrap();
    let text = fs::read_to_string(&index).unwrap().replace("late-1-1.gpkg", "late-1-1.signed.gpkg");
    fs::write(&index, text).unwrap();
    sign_list();
    assert!(run(&["refresh"], true).0);
    let (ok, err) = run(&["install", "late", "foreign"], true);
    assert!(!ok && w.file("late").is_none() && w.file("foreign").is_none());
    assert_eq!(err, "error: nothing was installed, because app-misc/foreign-1 has a bad signature: \
        made by a key that is not ours\n");
    let (ok, err) = run(&["install", "late"], true);
    assert!(ok && w.file("late").is_some(), "{err}");
}

// --- what must never lose the user's data --------------------------------

#[test]
fn missing_shards_are_empty() {
    // binrepos.conf lists releases that do not exist yet (C54).
    let mut w = World::new("missing");
    w.publish("app-misc/hello-1", "", "", &[("hello", Some("1"), 0o644)]);
    let run = |uris: String| {
        let out = Command::new(env!("CARGO_BIN_EXE_yoi"))
            .arg("--root").arg(w.root()).args(["--unverified", "refresh"]).env("YOI_BINHOST", uris).output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stdout).into_owned()
            + &String::from_utf8_lossy(&out.stderr))
    };
    let (here, none) = (w.dir.join("binhost"), w.dir.join("nothing"));
    let (ok, text) = run(format!("file://{} file://{}", here.display(), none.display()));
    assert!(ok && text.contains("1 packages"), "{text}");
    // Not one of them: a wrong address, never an empty repository.
    let (ok, text) = run(format!("file://{}", none.display()));
    assert!(!ok, "{text}");
}

#[test]
fn merged_directories() {
    use std::os::unix::fs::symlink;
    let mut w = World::new("merged");
    fs::create_dir_all(w.root().join("usr/bin")).unwrap();
    symlink("usr/bin", w.root().join("sbin")).unwrap();
    // An absolute link means "from the root", not from the running system.
    fs::create_dir_all(w.root().join("data")).unwrap();
    symlink("/data", w.root().join("srv")).unwrap();
    w.publish("app-misc/tool-1", "", "", &[("sbin", D, 0), ("sbin/tool", Some("1"), 0o755),
        ("srv", D, 0), ("srv/yoi2-cli-merged", Some("in the root"), 0o644)]);
    w.publish("app-misc/other-1", "", "", &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/tool", Some("other"), 0o755)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "tool"]);
    assert_eq!(w.file("data/yoi2-cli-merged").as_deref(), Some("in the root"));
    // Same file by another path: a collision.
    let (ok, text) = w.yoi(&["install", "other"]);
    assert!(!ok && text.contains("belongs to app-misc/tool-1"), "{text}");
    // The new version names the same file by its real path: still there.
    w.publish("app-misc/tool-2", "", "", &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/tool", Some("2"), 0o755)]);
    w.ok(&["update"]);
    assert_eq!(w.file("usr/bin/tool").as_deref(), Some("2"));
}

#[test]
fn a_package_published_again_meanwhile() {
    let mut w = World::new("republished");
    let old = w.dir.join("binhost/app-misc__foo-1-1.gpkg.tar");
    w.publish("app-misc/foo-1", "", "", &[("foo", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    fs::remove_file(&old).unwrap();
    // Gone for good: one more try, then the error.
    let (ok, text) = w.yoi(&["install", "foo"]);
    assert!(!ok && text.contains("starting over") && text.contains("not found"), "{text}");
    w.publish("app-misc/foo-2", "", "", &[("foo", Some("2"), 0o644)]);
    assert!(w.ok(&["install", "foo"]).contains("starting over"));
    assert_eq!(w.file("foo").as_deref(), Some("2"));

    // Another build under the same name.
    w.publish("app-misc/bar-1", "", "", &[("bar", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.entries.pop();
    w.publish("app-misc/bar-1", "", "", &[("bar", Some("another"), 0o644)]);
    let text = w.ok(&["install", "bar"]);
    assert!(text.contains("starting over") && w.file("bar").as_deref() == Some("another"), "{text}");
    // Damaged for good: one more try, then the error.
    fs::write(w.dir.join("binhost/app-misc__foo-2-1.gpkg.tar"), "x").unwrap();
    let (ok, text) = w.yoi(&["install", "--reinstall", "foo"]);
    assert!(!ok && text.matches("starting over").count() == 1 && text.contains("download damaged"), "{text}");
}

#[test]
fn a_file_moves_to_another_package() {
    // foo-2 gives usr/tool to foo-tools, which is installed first.
    let mut w = World::new("moves");
    w.publish("app-misc/foo-1", "", "", &[("usr", D, 0), ("usr/tool", Some("1"), 0o755), ("usr/foo", Some("1"), 0o755)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "foo"]);
    w.publish("app-misc/foo-tools-2", "!<app-misc/foo-2", "", &[("usr", D, 0), ("usr/tool", Some("2"), 0o755)]);
    w.publish("app-misc/foo-2", "app-misc/foo-tools", "", &[("usr", D, 0), ("usr/foo", Some("2"), 0o755)]);
    w.ok(&["update"]);
    assert_eq!(w.file("usr/tool").as_deref(), Some("2"));
    assert_eq!(w.ok(&["list"]), "app-misc/foo 2\napp-misc/foo-tools 2\n");
}

#[test]
fn user_configuration_survives() {
    use std::os::unix::fs::symlink;
    let mut w = World::new("config");
    let conf = |main: &'static str| vec![("etc", D, 0), ("etc/same.conf", Some("default"), 0o644),
        ("etc/main.conf", Some(main), 0o644), ("etc/link", Some("->same.conf"), 0), ("etc/moved.conf", Some(main), 0o644)];
    w.publish("app-misc/foo-1", "", "", &conf("v1"));
    w.ok(&["refresh"]);
    w.ok(&["install", "foo"]);
    let etc = w.root().join("etc");
    fs::write(etc.join("same.conf"), "mine").unwrap();
    fs::write(etc.join("main.conf"), "mine").unwrap();
    fs::remove_file(etc.join("link")).unwrap();
    fs::write(etc.join("link"), "my own file").unwrap();
    fs::write(etc.join("mine.txt"), "elsewhere").unwrap();
    fs::remove_file(etc.join("moved.conf")).unwrap();
    symlink("mine.txt", etc.join("moved.conf")).unwrap();
    w.publish("app-misc/foo-2", "", "", &conf("v2"));
    w.ok(&["update"]);
    assert_eq!(w.file("etc/main.conf").as_deref(), Some("mine"));
    assert_eq!(w.file("etc/._cfg0000_main.conf").as_deref(), Some("v2"));
    assert_eq!(w.file("etc/link").as_deref(), Some("my own file"));
    assert_eq!(fs::read_link(etc.join("moved.conf")).unwrap(), std::path::Path::new("mine.txt"));
    // The default did not change between the two versions: nothing to report.
    assert_eq!(w.file("etc/same.conf").as_deref(), Some("mine"));
    assert_eq!(w.file("etc/._cfg0000_same.conf"), None);
    // Installing the same version again does not pile up copies.
    w.ok(&["--reinstall", "install", "foo"]);
    assert_eq!(w.file("etc/._cfg0001_main.conf"), None);
    // Removing the package leaves what the user made.
    w.ok(&["remove", "foo"]);
    assert_eq!(w.file("etc/main.conf").as_deref(), Some("mine"));
    assert_eq!(w.file("etc/link").as_deref(), Some("my own file"));
    assert!(fs::read_link(etc.join("moved.conf")).is_ok());
}

#[test]
fn no_answer_is_no() {
    let mut w = World::new("eof");
    w.publish("app-misc/hello-1", "", "", &[("hello", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "hello"]);
    let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(w.root()).args(["remove", "hello"])
        .stdin(std::process::Stdio::null()).output().unwrap();
    assert!(w.file("hello").is_some(), "{}", String::from_utf8_lossy(&out.stdout));
    let error = String::from_utf8_lossy(&out.stderr);
    assert!(!out.status.success() && error.contains("no answer: nothing was changed"), "{error}");
    assert!(!w.terminal("n\n", "remove hello").contains("error") && w.file("hello").is_some());
}

#[test]
fn help_is_also_a_word() {
    let mut w = World::new("help");
    w.publish("app-misc/viewer-1", "", "Shows help files", &[("v", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    assert!(w.ok(&["search", "help"]).contains("app-misc/viewer 1"));
    assert!(w.ok(&["help"]).starts_with("usage:") && w.ok(&["search", "--help"]).starts_with("usage:"));
}

#[test]
fn a_collision_tells_what_to_do() {
    let mut w = World::new("advice");
    w.publish("app-misc/old-1", "", "", &[("tool", Some("old"), 0o755)]);
    for p in ["b", "c"] {
        w.publish(&format!("app-misc/{p}-1"), "", "", &[(p, Some("1"), 0o644)]);
    }
    w.ok(&["refresh"]);
    w.ok(&["install", "old", "b", "c"]);
    w.publish("app-misc/b-2", "", "", &[("b", Some("2"), 0o644), ("tool", Some("b"), 0o755)]);
    w.publish("app-misc/c-2", "", "", &[("c", Some("2"), 0o644)]);
    let (ok, text) = w.yoi(&["update"]);
    assert!(!ok && text.contains("sudo yoi remove app-misc/old\n") && text.contains("sudo yoi hold app-misc/b "), "{text}");
    w.ok(&["hold", "app-misc/b"]);
    w.ok(&["update"]);
    assert_eq!((w.file("b").as_deref(), w.file("c").as_deref()), (Some("1"), Some("2")));
}

#[test]
fn a_damaged_entry_is_named_and_repaired() {
    let mut w = World::new("damaged");
    w.publish("app-misc/lib-1", "", "", &[("lib", Some("1"), 0o644)]);
    w.publish("app-misc/a-1", "app-misc/lib", "", &[("a", Some("1"), 0o644)]);
    w.publish("app-misc/b-1", "", "", &[("b", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "a", "b"]);
    let entry = w.root().join("var/db/pkg/app-misc/a-1");
    // Not text any more, and zeros.
    for bytes in [&b"\xff\xfe\x80"[..], &[0; 20]] {
        for file in ["RDEPEND", "SLOT"] {
            fs::write(entry.join(file), bytes).unwrap();
            // The cache goes by the directory.
            fs::rename(entry.join(file), entry.join("x")).and_then(|_| fs::rename(entry.join("x"), entry.join(file))).unwrap();
            for command in [&["remove", "lib"][..], &["remove", "b"], &["update"], &["install", "b"]] {
                let (ok, text) = w.yoi(command);
                assert!(!ok && text.contains("app-misc/a-1") && text.contains("sudo yoi --reinstall install app-misc/a"), "{file} {bytes:?} {command:?} {text}");
            }
            assert!(w.file("lib").is_some() && w.file("b").is_some());
            let (ok, text) = w.yoi(&["check"]);
            assert!(!ok && text.contains("app-misc/a-1: file list: its entry in /var/db/pkg is damaged\n"), "{text}");
            w.ok(&["--reinstall", "install", "app-misc/a"]);
            w.ok(&["check"]);
            assert!(w.yoi(&["remove", "lib"]).1.contains("app-misc/a-1 needs"));
        }
        // The list of files: the others can go on.
        fs::write(entry.join("CONTENTS"), bytes).unwrap();
        w.ok(&["owner", "/b"]);
        w.ok(&["--reinstall", "install", "b"]);
        assert!(w.yoi(&["check"]).1.contains("app-misc/a-1: file list: "));
        w.ok(&["--reinstall", "install", "a"]);
        w.ok(&["check"]);
    }
    // Everything gone.
    for f in fs::read_dir(&entry).unwrap() {
        fs::remove_file(f.unwrap().path()).unwrap();
    }
    assert!(w.yoi(&["check"]).1.contains("app-misc/a-1: file list: lost"));
    w.ok(&["--reinstall", "install", "a"]);
    w.ok(&["check"]);
}

#[test]
fn files_that_only_root_can_read_are_not_damaged() {
    use std::os::unix::{fs::MetadataExt, process::CommandExt};
    let mut w = World::new("unread");
    w.publish("app-misc/a-1", "", "", &[("secret", Some("1"), 0o600), ("open", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "a"]);
    fs::set_permissions(w.root().join("secret"), fs::Permissions::from_mode(0o0)).unwrap();
    let yoi = w.dir.join("yoi"); // where another user can reach it
    fs::copy(env!("CARGO_BIN_EXE_yoi"), &yoi).unwrap();
    let check = || {
        let mut c = Command::new(&yoi);
        if fs::metadata(&w.dir).unwrap().uid() == 0 {
            c.uid(65534).gid(65534);
        }
        let out = c.current_dir("/").arg("--root").arg(w.root()).arg("check").output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stdout).into_owned() + &String::from_utf8_lossy(&out.stderr))
    };
    assert_eq!(check(), (true, "1 packages checked; 1 files can only be read by root: sudo yoi check\n".into()));
    fs::write(w.root().join("open"), "broken").unwrap();
    let (ok, text) = check();
    assert!(!ok && text.contains("a-1: /open: changed\n") && text.contains("error: 1 files") && text.contains("read by root"), "{text}");
}

#[test]
fn a_hostile_index_cannot_write_outside_the_cache() {
    let mut w = World::new("hostile");
    w.publish("app-misc/hello-1", "", "", &[("hello", Some("1"), 0o644)]);
    let index = w.dir.join("binhost/Packages");
    let text = fs::read_to_string(&index).unwrap();
    fs::copy(w.dir.join("binhost/app-misc__hello-1-1.gpkg.tar"), w.dir.join("evil")).unwrap();
    fs::write(&index, text.replace("PATH: app-misc__hello-1-1.gpkg.tar", "PATH: ../../../../evil")).unwrap();
    let (ok, _) = w.yoi(&["refresh"]);
    assert!(!ok);
}

#[test]
fn two_at_once() {
    // One waits at its question while the other wants to install.
    let mut w = World::new("lock");
    w.publish("app-misc/a-1", "", "", &[("file", Some("a"), 0o644)]);
    w.publish("app-misc/b-1", "", "", &[("file", Some("b"), 0o644)]);
    w.ok(&["refresh"]);
    let mut first = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(w.root()).args(["--unverified", "install", "a"])
        .env("YOI_BINHOST", format!("file://{}", w.dir.join("binhost").display()))
        .stdin(std::process::Stdio::piped()).stdout(std::process::Stdio::piped()).spawn().unwrap();
    let mut seen = Vec::new();
    let mut byte = [0u8];
    while !seen.ends_with(b"Proceed?") {
        std::io::Read::read_exact(first.stdout.as_mut().unwrap(), &mut byte).unwrap();
        seen.push(byte[0]);
    }
    let (_, second) = w.yoi(&["install", "b"]);
    std::io::Write::write_all(&mut first.stdin.take().unwrap(), b"y\n").unwrap();
    std::io::Read::read_to_end(first.stdout.as_mut().unwrap(), &mut seen).unwrap();
    first.wait().unwrap();
    // Whoever came first, no file changed owner behind the other's back.
    assert_eq!((w.ok(&["list"]).as_str(), w.file("file").as_deref()), ("app-misc/a 1\n", Some("a")), "{second}");
}

#[test]
fn names_that_are_not_clear() {
    let mut w = World::new("names");
    w.publish("app-misc/hello-1", "", "", &[("hello", Some("x"), 0o644)]);
    w.ok(&["refresh"]);
    // Two programs with one name: which one?  A library of that name does not count.
    for (cpv, n) in [("games-emulation/dolphin-1", "a"), ("kde-apps/dolphin-1", "b"), ("app-text/tree-1", "c"), ("dev-cpp/tree-1", "d")] {
        w.publish(cpv, "", "", &[(n, Some("x"), 0o644)]);
    }
    w.ok(&["refresh"]);
    let (ok, text) = w.yoi(&["install", "dolphin"]);
    assert!(!ok && text.contains("ambiguous: games-emulation/dolphin, kde-apps/dolphin"), "{text}");
    assert!(w.ok(&["install", "tree"]).contains("installing app-text/tree-1"));
    let (ok, text) = w.yoi(&["install", "sets"]);
    assert!(!ok && text.contains("sets: not in the repository"), "{text}");
}

#[test]
fn what_nothing_needs() {
    let mut w = World::new("unneeded");
    for (cpv, deps) in [("sys-apps/base-1", "dev-libs/core"), ("dev-libs/core-1", ""), ("dev-libs/gui-1", "dev-libs/core"),
        ("dev-libs/either-1", ""), ("app-misc/edit-1", "dev-libs/gui || ( dev-libs/either dev-libs/nowhere )"),
        ("app-misc/draw-1", "dev-libs/gui"), ("app-misc/play-1", "dev-libs/sound"), ("dev-libs/sound-1", "")] {
        let name = cpv.split('/').next_back().unwrap().to_string();
        w.publish(cpv, deps, "", &[(name.as_str(), Some("x"), 0o644)]);
    }
    w.ok(&["refresh"]);
    let repo = w.root().join("usr/share/yoicore/repo");
    fs::create_dir_all(repo.join("sets")).unwrap();
    fs::write(repo.join("sets/art"), "app-misc/draw\napp-misc/play\n").unwrap();
    w.ok(&["install", "base", "edit"]);
    // Nothing is guessed on a system that cannot say what its base is.
    let (ok, text) = w.yoi(&["unneeded"]);
    assert!(!ok && text.contains("cannot tell"), "{text}");
    fs::create_dir_all(repo.join("profiles/yoicore/amd64")).unwrap();
    fs::write(repo.join("profiles/yoicore/amd64/packages"), "# base\n*sys-apps/base\n").unwrap();
    assert_eq!(w.ok(&["unneeded"]), "");
    w.ok(&["install", "@art"]);
    assert_eq!(w.file("var/lib/yoi/world").as_deref(), Some("sys-apps/base\napp-misc/edit\n"));
    assert_eq!(w.file("var/lib/yoi/world_sets").as_deref(), Some("@art\n"));

    let (ok, text) = w.yoi(&["remove", "base"]);
    assert!(!ok && text.contains("part of the base system"), "{text}");
    // The last member of a || group is needed too.
    let (ok, text) = w.yoi(&["remove", "either"]);
    assert!(!ok && text.contains("app-misc/edit-1 needs"), "{text}");

    w.ok(&["remove", "edit"]);
    assert_eq!(w.ok(&["unneeded"]), "dev-libs/either-1\n", "gui is still needed by draw");
    assert_eq!(w.file("var/lib/yoi/world").as_deref(), Some("sys-apps/base\n"));
    w.ok(&["remove", "--unneeded"]);
    // A set goes away with what only it needed.
    w.ok(&["remove", "--unneeded", "@art"]);
    assert_eq!(w.ok(&["list"]), "dev-libs/core 1\nsys-apps/base 1\n");
    assert_eq!(w.file("var/lib/yoi/world_sets").as_deref(), Some(""));

    w.ok(&["install", "play", "draw", "edit"]);
    w.ok(&["remove", "--unneeded", "play"]);
    // A package installed by other means is not in the world file; it stays
    // and keeps what it needs.
    fs::write(w.root().join("var/lib/yoi/world"), "sys-apps/base\napp-misc/edit\n").unwrap();
    w.ok(&["remove", "--unneeded", "edit"]);
    assert_eq!(w.ok(&["list"]), "app-misc/draw 1\ndev-libs/core 1\ndev-libs/gui 1\nsys-apps/base 1\n");
}

#[test]
fn questions_about_installed_packages() {
    let mut w = World::new("ask");
    w.publish("app-misc/hello-1", "", "Says hello", &[("usr", D, 0), ("usr/bin", D, 0),
        ("usr/bin/hello", Some("1"), 0o755), ("etc", D, 0), ("etc/hello.conf", Some("c"), 0o644)]);
    w.publish("app-misc/friend-1", "app-misc/hello", "", &[("usr", D, 0), ("usr/friend", Some("f"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "friend"]);
    assert_eq!(w.ok(&["files", "hello"]), "/etc/hello.conf\n/usr/bin/hello\n");
    assert!(w.ok(&["owner", "hello", "/usr/friend"]).contains("/usr/friend is from app-misc/friend-1"));
    assert!(!w.yoi(&["owner", "/usr/nobody"]).0);
    assert!(w.ok(&["info", "hello"]).contains("Needed by   : app-misc/friend"));

    // The first setup of a package, on the terminal.
    assert!(w.yoi(&["configure", "hello"]).1.contains("no setup of its own"));
    let vdb = w.root().join("var/db/pkg/app-misc/hello-1");
    fs::write(vdb.join("DEFINED_PHASES"), "config\n").unwrap();
    let engine = w.dir.join("engine");
    fs::write(&engine, "#!/bin/sh\nread -r answer; echo \"${1##*/} $2 $answer\"\n").unwrap();
    fs::set_permissions(&engine, fs::Permissions::from_mode(0o755)).unwrap();
    let cmd = format!("echo secret | YOI_EBUILD='{}' '{}' --root '{}' configure =app-misc/hello-1",
        engine.display(), env!("CARGO_BIN_EXE_yoi"), w.root().display());
    let out = Command::new("sh").arg("-c").arg(cmd).output().unwrap();
    assert_eq!(String::from_utf8_lossy(&out.stdout), "hello-1.ebuild config secret\n");

    fs::write(w.root().join("etc/hello.conf"), "mine").unwrap();
    assert!(w.ok(&["check"]).contains("2 packages checked"));
    fs::write(w.root().join("usr/bin/hello"), "broken").unwrap();
    fs::remove_file(w.root().join("usr/friend")).unwrap();
    let (ok, text) = w.yoi(&["check"]);
    assert!(!ok && text.contains("app-misc/hello-1: /usr/bin/hello: changed")
        && text.contains("app-misc/friend-1: /usr/friend: missing"), "{text}");
    let world = w.file("var/lib/yoi/world");
    w.ok(&["--reinstall", "install", "hello", "friend"]);
    w.ok(&["check", "hello", "friend"]);
    assert_eq!(w.file("var/lib/yoi/world"), world);
    // A cache that every system makes for itself is not damaged.
    w.publish("dev-libs/glib-2", "", "", &[("giomodule.cache", Some(""), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "glib"]);
    fs::write(w.root().join("giomodule.cache"), "made here").unwrap();
    w.ok(&["check"]);
    fs::remove_file(w.root().join("giomodule.cache")).unwrap();
    assert!(!w.yoi(&["check"]).0);
    // Nor is an empty file that the kernel's script removes.
    w.ok(&["remove", "glib"]);
    w.publish("sys-kernel/k-1", "", "", &[
        ("usr/src/arch/x86/boot/initrd", Some(""), 0o644), ("lib/modules/1/modules.dep", Some("a"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "k"]);
    fs::remove_file(w.root().join("usr/src/arch/x86/boot/initrd")).unwrap();
    fs::write(w.root().join("lib/modules/1/modules.dep"), "a b").unwrap();
    w.ok(&["check"]);

    // Mistyped words.
    assert!(w.yoi(&["install", "helo"]).1.contains("Did you mean hello?"));
    assert!(w.yoi(&["remove", "frend"]).1.contains("Did you mean friend?"));
    assert!(w.yoi(&["instal", "hello"]).1.contains("Did you mean install?"));
    let (ok, text) = w.yoi(&["search", "hello", "nobody"]);
    assert!(!ok && text.contains("no package has hello and nobody"), "{text}");
    // Not a full update instead.
    let (ok, text) = w.yoi(&["update", "hello"]);
    assert!(!ok && text.contains("yoi update takes no names; for one package: yoi install NAME"), "{text}");
}

#[test]
fn no_network() {
    let w = World::new("offline");
    let start = std::time::Instant::now();
    let mut yoi = Command::new(env!("CARGO_BIN_EXE_yoi"));
    for proxy in ["ALL_PROXY", "HTTPS_PROXY", "HTTP_PROXY"] {
        yoi.env_remove(proxy).env_remove(proxy.to_lowercase());
    }
    let out = yoi.arg("--root").arg(w.root()).arg("refresh").env("YOI_BINHOST", "http://127.0.0.1:1/packages").output().unwrap();
    let text = String::from_utf8_lossy(&out.stderr);
    assert!(!out.status.success() && text.starts_with("error: no connection to 127.0.0.1:1 ("), "{text}");
    assert!(start.elapsed().as_secs() < 4, "it waits too long");
}

#[test]
fn hold_download_and_clean() {
    let mut w = World::new("hold");
    let tool = |v: &'static str| vec![("tool", Some(v), 0o644)];
    w.publish("app-misc/tool-1", "", "", &tool("1"));
    w.publish("app-misc/more-1", "=app-misc/tool-1", "", &[("more", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "more"]);
    w.publish("app-misc/tool-2", "", "", &tool("2"));
    assert_eq!(w.ok(&["hold", "tool"]), "app-misc/tool\n");
    let text = w.ok(&["update"]);
    assert!(text.contains("app-misc/tool-1 is held; 2 is available") && w.file("tool").as_deref() == Some("1"), "{text}");
    assert!(w.yoi(&["install", "tool"]).1.contains("which is held"));
    w.ok(&["unhold", "tool"]);
    // What would break an installed package waits, with a note.
    let text = w.ok(&["update"]);
    assert!(text.contains("app-misc/tool-2 is left out: app-misc/tool-2 would break the installed app-misc/more-1"), "{text}");
    w.publish("app-misc/more-2", "app-misc/tool", "", &[("more", Some("2"), 0o644)]);
    w.ok(&["--download-only", "update"]);
    assert_eq!(w.file("tool").as_deref(), Some("1"));
    assert!(w.root().join("var/cache/yoi/pkgs/app-misc__tool-2-1.gpkg.tar").exists());
    w.ok(&["clean"]);
    assert!(!w.root().join("var/cache/yoi/pkgs").exists());
}

#[test]
fn a_run_deletes_its_downloads() {
    let mut w = World::new("downloads");
    w.publish("app-misc/a-1", "", "", &[("a", Some("a"), 0o644)]);
    w.publish("app-misc/b-1", "", "", &[("a", Some("b"), 0o644)]);
    w.ok(&["refresh"]);
    let here = |cpv: &str| w.root().join(format!("var/cache/yoi/pkgs/app-misc__{cpv}-1.gpkg.tar")).exists();
    w.ok(&["--download-only", "install", "b"]);
    w.ok(&["install", "a"]);
    assert_eq!((here("a-1"), here("b-1")), (false, true), "only its own");
    // Kept for the next try.
    assert!(!w.yoi(&["install", "b"]).0 && here("b-1"));
    assert!(w.ok(&["clean"]).contains("the downloaded packages are deleted") && !here("b-1"));
}

const UNFINISHED: &str = "var/lib/yoi/unfinished";

#[test]
fn an_update_cut_short_is_finished() {
    let mut w = World::new("cut");
    let file = |name: &'static str, v: &'static str| vec![(name, Some(v), 0o644)];
    let kernel = "SLOT: 6.1\nDEFINED_PHASES: postinst\nk-2.ebuild: EAPI=8";
    w.publish("app-misc/a-1", "", "", &file("a", "1"));
    w.publish_as("sys-kernel/k-1", kernel, &file("k", "1"), &|m| m.to_vec());
    w.publish("app-misc/z-1", "sys-kernel/k", "", &file("z", "1"));
    w.ok(&["refresh"]);
    w.ok(&["install", "a", "z"]);
    assert_eq!(w.file(UNFINISHED), None);
    w.entries.clear();
    w.publish("app-misc/a-2", "", "", &file("a", "2"));
    w.publish_as("sys-kernel/k-2", kernel, &file("k", "2"), &|m| m.to_vec());
    w.publish("app-misc/z-2", "sys-kernel/k", "", &file("z", "2"));

    // Killed while the script of k-2 runs, as by a power cut.
    let (engine, log) = (w.dir.join("engine"), w.dir.join("log"));
    let script = |then: &str| {
        fs::write(&engine, format!("#!/bin/sh\necho \"$2 ${{1##*/}}\" >> '{}'\n{then}\n", log.display())).unwrap();
        fs::set_permissions(&engine, fs::Permissions::from_mode(0o755)).unwrap();
    };
    let run = |w: &World, args: &[&str]| {
        let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(w.root()).args(["--yes", "--unverified"]).args(args)
            .env("YOI_BINHOST", format!("file://{}", w.dir.join("binhost").display())).env("YOI_EBUILD", &engine).output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stdout).into_owned() + &String::from_utf8_lossy(&out.stderr))
    };
    script("kill -9 $PPID");
    let (ok, text) = run(&w, &["update"]);
    assert!(!ok && w.file("k").as_deref() == Some("2"), "{text}");
    let left = w.file(UNFINISHED).unwrap();
    assert!(left.contains("sys-kernel/k-2:6.1\n") && left.contains("app-misc/z-2:0\n"), "{left}");
    // What reached the disk only by name.
    let vdb = w.root().join("var/db/pkg/sys-kernel/k-2");
    for f in fs::read_dir(&vdb).unwrap() {
        fs::write(f.unwrap().path(), "").unwrap();
    }
    fs::write(w.root().join("k"), "").unwrap();
    let (ok, text) = w.yoi(&["check"]);
    assert!(!ok && text.contains("sys-kernel/k-2: file list: lost in a power cut"), "{text}");

    // Looking changes nothing.
    let text = w.ok(&["--dry-run", "update"]);
    assert!(text.contains("was interrupted") && text.contains("sys-kernel/k-2  (was 2)") && w.file(UNFINISHED).is_some(), "{text}");
    // Another installation does not end it.
    w.publish("app-misc/new-1", "", "", &file("new", "1"));
    w.ok(&["refresh"]);
    let text = w.ok(&["install", "new"]);
    assert!(text.contains("sudo yoi update finishes it"), "{text}");
    let left = w.file(UNFINISHED).unwrap();
    assert!(left.contains("k-2:6.1") && !left.contains("new-1"), "{left}");

    script("");
    fs::remove_file(&log).unwrap();
    let (ok, text) = run(&w, &["update"]);
    assert!(ok && text.contains(":: the last update was interrupted: this one finishes it"), "{text}");
    assert!(!text.contains("up to date") && !text.contains("unowned"), "{text}");
    assert_eq!(["a", "k", "z"].map(|f| w.file(f).unwrap()), ["2", "2", "2"]);
    assert_eq!(fs::read_to_string(&log).unwrap(), "postinst k-2.ebuild\n");
    assert_eq!(w.file("var/db/pkg/sys-kernel/k-2/SLOT").unwrap().trim(), "6.1");
    assert_eq!(w.file(UNFINISHED), None);
    w.ok(&["check"]);
    let text = w.ok(&["update"]);
    assert!(text.contains("everything is up to date") && !text.contains("interrupted"), "{text}");
}

#[test]
fn a_power_cut_empties_new_configuration() {
    let mut w = World::new("emptied");
    for p in ["p", "q"] {
        w.publish(&format!("app-misc/{p}-1"), "", "", &[("etc", D, 0), (&format!("etc/{p}"), Some("rules"), 0o644), (&format!("etc/{p}.none"), Some(""), 0o644)]);
    }
    w.ok(&["refresh"]);
    w.ok(&["install", "p", "q"]);
    for entry_too in [false, true] {
        for p in ["p", "q"] {
            fs::write(w.root().join("etc").join(p), "").unwrap();
        }
        if entry_too {
            for f in fs::read_dir(w.root().join("var/db/pkg/app-misc/p-1")).unwrap() {
                fs::write(f.unwrap().path(), "").unwrap();
            }
        }
        fs::write(w.root().join(UNFINISHED), "app-misc/p-1:0\n").unwrap();
        let text = w.ok(&["update"]);
        assert_eq!(w.file("etc/p").as_deref(), Some("rules"), "{text}");
        assert!(text.contains("etc/p was empty") && !w.root().join("etc/._cfg0000_p").exists(), "{text}");
        assert_eq!((w.file("etc/q").as_deref(), w.file(UNFINISHED)), (Some(""), None), "the user's own choice");
    }
    w.ok(&["install", "--reinstall", "q"]);
    assert_eq!(w.file("etc/q").as_deref(), Some(""));
}

#[test]
fn a_cut_between_two_versions_heals() {
    // As text, p-10 comes before p-9.
    let mut w = World::new("twoversions");
    let fields = |v: &str| format!("SLOT: 0\nDEFINED_PHASES: postrm\np-{v}.ebuild: EAPI=8");
    for v in ["9", "10"] {
        w.publish_as(&format!("app-misc/p-{v}"), &fields(v), &[("p", Some(v), 0o644)], &|m| m.to_vec());
        w.ok(&["refresh"]);
        if v == "9" {
            w.ok(&["install", "p"]);
        }
    }
    let (ok, text) = w.scripted("[ $2 != postrm ] || kill -9 $PPID", &["update"]);
    assert!(!ok && w.ok(&["list"]).lines().count() == 2, "{text}");
    let (ok, text) = w.scripted("", &["update"]);
    assert!(ok && text.contains("p-10  (was 9)") && w.ok(&["list"]) == "app-misc/p 10\n", "{text}");
    assert_eq!(w.file("p").as_deref(), Some("10"));
    assert!(w.ok(&["update"]).contains("everything is up to date"));
}

#[test]
fn a_kernel_whose_script_failed_is_installed_again() {
    let mut w = World::new("failedscript");
    // Read with bzip2, which this one is not.
    fs::create_dir_all(w.dir.join("bin")).unwrap();
    fs::write(w.dir.join("bin/bzip2"), "#!/bin/sh\ncat >/dev/null\nprintf '\\nkernel-install_install_all ()\\n'\n").unwrap();
    fs::set_permissions(w.dir.join("bin/bzip2"), fs::Permissions::from_mode(0o755)).unwrap();
    let kernel = "SLOT: 1\nDEFINED_PHASES: postinst\nk-1.ebuild: EAPI=8\nINHERITED: dist-kernel-utils\nenvironment.bz2: x";
    w.publish_as("sys-kernel/k-1", kernel, &[("k", Some("1"), 0o644)], &|m| m.to_vec());
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    let fails = "[ $2 != postinst ] || exit 1";
    let left = Some("sys-kernel/k-1:1\n");
    for args in [&["install", "k", "a"][..], &["update"], &["update"]] {
        let (ok, text) = w.scripted(fails, args);
        assert!(ok && text.contains("yoi update installs sys-kernel/k-1 again until it works"), "{text}");
        assert_eq!(w.file(UNFINISHED).as_deref(), left, "{text}");
    }
    let (ok, text) = w.scripted("", &["update"]);
    assert!(ok && text.contains("sys-kernel/k-1  (was 1)") && w.file(UNFINISHED).is_none(), "{text}");
}

#[test]
fn an_unfinished_update_ends_when_nothing_can_be_done() {
    let mut w = World::new("ends");
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "a"]);
    w.entries.clear();
    w.publish("app-misc/other-1", "", "", &[("other", Some("1"), 0o644)]);
    let record = w.root().join(UNFINISHED);
    fs::create_dir_all(record.parent().unwrap()).unwrap();
    // One is no longer offered, one no longer installed.
    fs::write(&record, "app-misc/a-1:0\napp-misc/removed-1:0\n").unwrap();
    let text = w.ok(&["--dry-run", "update"]);
    assert!(text.contains("interrupted") && !text.contains("up to date") && record.exists(), "{text}");
    let text = w.ok(&["update"]);
    assert!(text.contains("app-misc/a-1: not in the repository, kept") && text.contains("everything is up to date"), "{text}");
    assert!(!record.exists() && !w.ok(&["update"]).contains("interrupted"));
}

#[test]
fn what_a_failed_update_installed_stays() {
    let mut w = World::new("fails");
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    w.publish("app-misc/b-1", "app-misc/a", "", &[("b", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "b"]);
    w.publish("app-misc/a-2", "", "", &[("a", Some("2"), 0o644)]);
    w.publish("app-misc/b-2", "app-misc/a", "", &[("a", Some("b"), 0o644)]);
    // a-2 is whole and on the disk: not once more with each try.
    for steps in ["Packages (2)", "Packages (1)"] {
        let (ok, text) = w.yoi(&["update"]);
        assert!(!ok && text.contains(steps) && text.contains("belongs to app-misc/a-2"), "{text}");
    }
}

#[test]
fn a_library_changes_under_its_users() {
    let mut w = World::new("abi");
    let add = |w: &mut World, cpv: &str, fields: &str, file: &str, text: &str| {
        w.publish_as(cpv, fields, &[(file, Some(text), 0o644)], &|m| m.to_vec())
    };
    add(&mut w, "dev-libs/icu-78", "SLOT: 0/78\nPROVIDES: x86_64: libicu.so.78", "libicu.so.78", "78");
    add(&mut w, "app-misc/spell-1", "SLOT: 0\nBUILD_TIME: 5\nRDEPEND: dev-libs/icu:0/78=\nREQUIRES: x86_64: libicu.so.78", "spell", "old build");
    add(&mut w, "app-misc/theirs-1", "SLOT: 0\nREQUIRES: x86_64: libicu.so.78", "theirs", "1");
    w.ok(&["refresh"]);
    w.ok(&["install", "spell", "theirs"]);
    // theirs uses the library without saying so.
    let (ok, text) = w.yoi(&["remove", "spell", "icu"]);
    assert!(!ok && text.contains("app-misc/theirs-1 needs libicu.so.78"), "{text}");
    fs::create_dir_all(w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64")).unwrap();
    fs::write(w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64/packages"), "*app-misc/theirs\n").unwrap();
    assert_eq!(w.ok(&["unneeded"]), "");

    add(&mut w, "dev-libs/icu-79", "SLOT: 0/79\nPROVIDES: x86_64: libicu.so.79", "libicu.so.79", "79");
    let text = w.ok(&["update"]);
    assert!(text.contains("dev-libs/icu-79 is left out") && w.file("libicu.so.78").is_some(), "{text}");
    w.entries.retain(|e| !e.contains("spell-1") && !e.contains("icu-78"));
    add(&mut w, "app-misc/spell-1", "SLOT: 0\nBUILD_TIME: 9\nRDEPEND: dev-libs/icu:0/79=\nREQUIRES: x86_64: libicu.so.79", "spell", "new build");
    let text = w.ok(&["update"]);
    assert_eq!((w.file("spell").as_deref(), w.file("libicu.so.79").as_deref()), (Some("new build"), Some("79")), "{text}");
    // The old library stays for the program that still loads it.
    assert!(w.file("libicu.so.78").is_some() && text.contains("installed programs still use it"), "{text}");
}

#[test]
fn an_update_that_waits_names_the_culprit() {
    let mut w = World::new("waits");
    let icu = |w: &mut World, v: &str| w.publish_as(&format!("dev-libs/icu-{v}"), &format!("SLOT: 0/{v}"), &[("icu", Some(v), 0o644)], &|m| m.to_vec());
    icu(&mut w, "78");
    w.publish("app-misc/torrent-1", "dev-libs/icu:0/78=", "", &[("torrent", Some("1"), 0o644)]);
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "torrent", "a"]);
    // The repository dropped it, and an unrelated update comes at the same time.
    icu(&mut w, "79");
    w.publish("app-misc/a-2", "", "", &[("a", Some("2"), 0o644)]);
    w.entries.retain(|e| !e.contains("torrent-1") && !e.contains("icu-78"));
    w.publish("app-misc/new-1", "", "", &[("new", Some("1"), 0o644)]);
    let line = "\n1 update has to wait: app-misc/torrent is no longer in the repository (sudo yoi remove app-misc/torrent)\n";
    let text = w.ok(&["--dry-run", "update"]);
    assert!(text.contains("Packages (1)") && text.contains(line), "{text}");
    for left in ["1 package installed", ""] {
        let text = w.ok(&["update"]);
        assert!(text.contains(line) && text.contains(left) && !text.contains("up to date"), "{text}");
    }
    // What `update` cannot do is not announced as an update.
    assert!(!w.ok(&["install", "new"]).contains("waiting"));
    w.ok(&["remove", "app-misc/torrent"]);
    let text = w.ok(&["update"]);
    assert!(text.contains("dev-libs/icu-79") && !text.contains("to wait"), "{text}");

    // Still there, but not built again.
    let mut w2 = World::new("waits2");
    icu(&mut w2, "78");
    w2.publish("app-misc/video-1", "dev-libs/icu:0/78=", "", &[("video", Some("1"), 0o644)]);
    w2.ok(&["refresh"]);
    w2.ok(&["install", "video"]);
    w2.entries.retain(|e| e.contains("video-1"));
    icu(&mut w2, "79");
    let text = w2.ok(&["update"]);
    assert!(text.contains("\n1 update has to wait: app-misc/video has no new build yet (try again in some days)\n"), "{text}");
    w2.publish("app-misc/video-2", "dev-libs/icu:0/79=", "", &[("video", Some("2"), 0o644)]);
    w2.ok(&["hold", "video"]);
    let text = w2.ok(&["update"]);
    assert!(text.contains("to wait: app-misc/video is held (sudo yoi unhold app-misc/video)"), "{text}");
}

#[test]
fn an_installation_tells_of_updates() {
    let mut w = World::new("tells");
    w.publish("dev-libs/qt-1", "", "", &[("qt", Some("1"), 0o644)]);
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    assert!(!w.ok(&["install", "qt", "a"]).contains("waiting"));
    w.publish("dev-libs/qt-2", "", "", &[("qt", Some("2"), 0o644)]);
    w.publish("app-misc/a-2", "", "", &[("a", Some("2"), 0o644)]);
    for p in ["new", "other", "last"] {
        w.publish(&format!("app-misc/{p}-1"), "dev-libs/qt", "", &[(p, Some("1"), 0o644)]);
    }
    w.ok(&["refresh"]);
    let text = w.ok(&["install", "new"]);
    assert!(text.ends_with("note: 2 updates are waiting; a new program may need them: sudo yoi update\n"), "{text}");
    // One of them is this installation.
    let text = w.ok(&["install", "other", "a"]);
    assert!(text.contains("note: 1 update is waiting; a new program may need it: sudo yoi update\n"), "{text}");
    w.ok(&["update"]);
    assert!(!w.ok(&["install", "last"]).contains("waiting"));
}

#[test]
fn a_package_gets_another_name() {
    let mut w = World::new("moves");
    w.publish("x11-terms/term-1", "", "", &[("term", Some("1"), 0o755)]);
    w.publish("app-misc/user-1", "x11-terms/term", "", &[("user", Some("1"), 0o644)]);
    w.publish("app-misc/kept-1", "x11-terms/term", "", &[("kept", Some("1"), 0o644)]);
    w.publish("app-misc/zzz-1", "", "", &[("zzz", Some("1"), 0o644)]);
    let profiles = w.root().join("usr/share/yoicore/repo/profiles");
    fs::create_dir_all(profiles.join("yoicore/amd64")).unwrap();
    fs::write(profiles.join("yoicore/amd64/packages"), "*app-misc/zzz\n").unwrap();
    fs::write(profiles.join("moves"), "# comment\nmove x11-terms/term gui-terms/term\n").unwrap();
    let set = w.root().join("etc/yoi/sets/mine");
    fs::create_dir_all(set.parent().unwrap()).unwrap();
    fs::write(&set, "x11-terms/term\n").unwrap();
    w.ok(&["refresh"]);
    // Not renamed yet: the line does nothing.
    w.ok(&["install", "@mine", "x11-terms/term", "user", "kept", "zzz"]);
    assert!(w.ok(&["update"]).contains("everything is up to date"));
    assert_eq!(w.ok(&["list"]).lines().last(), Some("x11-terms/term 1"));

    // The same version under the new name; `kept` is not built again.
    w.entries.retain(|e| e.contains("kept-1"));
    w.publish("gui-terms/term-1", "", "", &[("term", Some("new"), 0o755)]);
    w.publish("app-misc/user-2", "gui-terms/term", "", &[("user", Some("2"), 0o644)]);
    w.publish("app-misc/zzz-2", "", "", &[("zzz", Some("2"), 0o644)]);
    w.ok(&["hold", "term"]);
    assert!(w.ok(&["update"]).contains("app-misc/zzz-2"));
    assert_eq!(w.file("term").as_deref(), Some("1"), "held");
    assert!(w.file("var/lib/yoi/world").unwrap().contains("x11-terms/term") && w.file("etc/yoi/hold").as_deref() == Some("x11-terms/term\n"));
    assert_eq!(w.ok(&["unneeded"]), "");
    w.ok(&["unhold", "term"]);
    let text = w.ok(&["update"]);
    assert!(text.contains("gui-terms/term-1  (was 1)") && !text.contains("lacks"), "{text}");
    assert_eq!(w.file("term").as_deref(), Some("new"));
    assert_eq!(w.ok(&["list"]), "app-misc/kept 1\napp-misc/user 2\napp-misc/zzz 2\ngui-terms/term 1\n");
    assert_eq!(w.file("var/lib/yoi/world").as_deref(), Some("app-misc/user\napp-misc/kept\napp-misc/zzz\ngui-terms/term\n"));
    assert_eq!(w.file("var/lib/yoi/set-members").as_deref(), Some("gui-terms/term\n"));
    let text = w.ok(&["update"]);
    assert!(text.contains("everything is up to date") && !text.contains("note"), "{text}");
    // `kept` asks for the old name, and so does the user's set.
    let (ok, text) = w.yoi(&["remove", "term"]);
    assert!(!ok && text.contains("app-misc/kept-1 needs gui-terms/term"), "{text}");
    fs::write(w.root().join("var/lib/yoi/world"), "app-misc/zzz\n").unwrap();
    assert_eq!(w.ok(&["unneeded"]), "app-misc/kept-1\napp-misc/user-2\n");
    w.ok(&["remove", "kept", "user"]);
    assert_eq!(w.ok(&["unneeded"]), "");
    // By its old name.
    w.ok(&["remove", "--force", "term"]);
    w.ok(&["install", "x11-terms/term"]);
    assert_eq!(w.file("var/lib/yoi/world").as_deref(), Some("app-misc/zzz\ngui-terms/term\n"));
}

#[test]
fn a_new_kernel_waits_for_the_driver() {
    let mut w = World::new("kernel");
    let kernel = |w: &mut World, v: &str| {
        w.publish_as(&format!("sys-kernel/vanilla-kernel-{v}"), &format!("SLOT: {v}\nPDEPEND: >=virtual/dist-kernel-{v}"),
            &[(&format!("vmlinuz-{v}"), Some("x"), 0o644)], &|m| m.to_vec());
        w.publish_as(&format!("virtual/dist-kernel-{v}"), &format!("SLOT: 0/{v}\nRDEPEND: ~sys-kernel/vanilla-kernel-{v}"),
            &[], &|m| m.to_vec());
    };
    let driver = |w: &mut World, v: &str, time: u32| {
        w.publish_as("x11-drivers/nvidia-drivers-595",
            &format!("SLOT: 0\nBUILD_TIME: {time}\nRDEPEND: virtual/dist-kernel:0/{v}="),
            &[("nvidia.ko", Some(v), 0o644)], &|m| m.to_vec());
    };
    kernel(&mut w, "6.18.1");
    driver(&mut w, "6.18.1", 5);
    w.ok(&["refresh"]);
    w.ok(&["install", "vanilla-kernel", "nvidia-drivers"]);
    kernel(&mut w, "6.18.2");
    let text = w.ok(&["update"]);
    assert!(w.file("vmlinuz-6.18.2").is_none() && text.contains("left out"), "{text}");
    w.entries.retain(|e| !e.contains("nvidia-drivers"));
    driver(&mut w, "6.18.2", 9);
    // Held: each version has its own slot, and still none comes.
    w.ok(&["hold", "vanilla-kernel"]);
    let text = w.ok(&["update"]);
    assert!(w.file("vmlinuz-6.18.2").is_none() && w.file("nvidia.ko").as_deref() == Some("6.18.1"), "{text}");
    assert!(text.contains("vanilla-kernel-6.18.1 is held; 6.18.2 is available"), "{text}");
    let (ok, text) = w.yoi(&["install", "vanilla-kernel"]);
    assert!(!ok && text.contains("which is held (yoi unhold sys-kernel/vanilla-kernel)"), "{text}");
    w.ok(&["unhold", "vanilla-kernel"]);
    let text = w.ok(&["update"]);
    assert_eq!((w.file("vmlinuz-6.18.2").as_deref(), w.file("nvidia.ko").as_deref()), (Some("x"), Some("6.18.2")), "{text}");
    assert!(w.file("vmlinuz-6.18.1").is_some(), "the old kernel stays");
}

#[test]
fn old_kernels_go() {
    let mut w = World::new("oldkernels");
    let boot = |w: &World, name: &str| fs::write(w.root().join("boot").join(name), "x").unwrap();
    let files = |v: &str| ["vmlinuz-V-dist", "System.map-V-dist", "config-V-dist", "initramfs-V-dist.img"].map(|f| f.replace('V', v));
    let add = |w: &mut World, v: &str| {
        w.publish_as(&format!("sys-kernel/vanilla-kernel-{v}"), &format!("SLOT: {}", v.trim_end_matches("-r1")), &[(&format!("modules-{v}"), Some("x"), 0o644)], &|m| m.to_vec());
        w.ok(&["refresh"]);
    };
    let left = |w: &World| -> Vec<String> {
        let mut all: Vec<String> = fs::read_dir(w.root().join("boot")).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).collect();
        all.retain(|n| n.starts_with("vmlinuz") || n.starts_with("initramfs"));
        all.sort();
        all
    };
    let kernels = |w: &World| w.ok(&["list"]).replace("sys-kernel/vanilla-kernel ", "");
    let running = |w: &World, v: &str| {
        fs::create_dir_all(w.root().join("proc/sys/kernel")).unwrap();
        fs::write(w.root().join("proc/sys/kernel/osrelease"), format!("{v}-dist\n")).unwrap();
    };
    fs::create_dir_all(w.root().join("boot/yoi/1")).unwrap();
    fs::create_dir_all(w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64")).unwrap();
    fs::write(w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64/packages"), "*sys-kernel/vanilla-kernel\n").unwrap();
    for v in ["6.18.1", "6.18.2-r1", "6.18.3", "6.18.10"] {
        add(&mut w, v);
        w.ok(&["install", "vanilla-kernel"]);
        files(v.trim_end_matches("-r1")).iter().for_each(|f| boot(&w, f));
    }
    // What an older yoi left, and what is not ours.
    ["vmlinuz-6.18.0-dist", "vmlinuz-6.18.0-dist.old", "initramfs-6.18.0-dist.img.old", "vmlinuz-6.18.0-mine", "yoi/1/vmlinuz-6.18.0-dist"].iter().for_each(|f| boot(&w, f));
    add(&mut w, "6.18.11");
    // Which kernel is in use? Nothing goes on a guess.
    let text = w.ok(&["update"]);
    assert!(!text.contains("newer kernels") && kernels(&w).lines().count() == 5 && left(&w).len() == 12, "{text}");

    // The kernel of the ISO, in a chroot: which of ours works is not known.
    running(&w, "6.17.60");
    for args in [&["--dry-run", "update"][..], &["--dry-run", "remove", "--unneeded"]] {
        let text = w.ok(args);
        assert!(!text.contains("newer kernels") && !text.contains("vanilla-kernel-6.18.1\n"), "{text}");
    }

    // The newest has no files in /boot: it does not count.
    running(&w, "6.18.2");
    add(&mut w, "6.18.12");
    w.ok(&["hold", "vanilla-kernel"]);
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "a"]);
    w.publish("app-misc/a-2", "", "", &[("a", Some("2"), 0o644)]);
    assert!(!w.ok(&["update"]).contains("newer kernels"));
    assert!(!left(&w).iter().any(|f| f.contains("6.18.0-dist")), "{:?}", left(&w));
    w.ok(&["unhold", "vanilla-kernel"]);
    // Nor do those that an interrupted update installed.
    fs::write(w.root().join(UNFINISHED), "sys-kernel/vanilla-kernel-6.18.10:6.18.10\nsys-kernel/vanilla-kernel-6.18.3:6.18.3\n").unwrap();
    assert!(!w.ok(&["--dry-run", "update"]).contains("newer kernels"));
    fs::remove_file(w.root().join(UNFINISHED)).unwrap();
    let text = w.ok(&["--dry-run", "update"]);
    assert!(text.contains("newer kernels are there:\n  sys-kernel/vanilla-kernel-6.18.1\n\n") && kernels(&w).contains("6.18.1\n"), "{text}");
    assert!(!text.contains("6.18.1: not in"), "{text}");
    w.ok(&["update"]);
    assert_eq!(kernels(&w), "app-misc/a 2\n6.18.10\n6.18.11\n6.18.12\n6.18.2-r1\n6.18.3\n");
    let two = |v: &str| [format!("initramfs-{v}-dist.img"), format!("vmlinuz-{v}-dist")];
    let mut want = [two("6.18.10"), two("6.18.2"), two("6.18.3")].concat();
    want.push("vmlinuz-6.18.0-mine".into());
    want.sort();
    assert_eq!(left(&w), want);
    assert!(w.root().join("boot/yoi/1/vmlinuz-6.18.0-dist").exists());

    // `remove`, too, and never the files of the one in use.
    w.ok(&["remove", "--force", "sys-kernel/vanilla-kernel:6.18.2", "sys-kernel/vanilla-kernel:6.18.3"]);
    want.retain(|f| !f.contains("6.18.3"));
    assert_eq!(left(&w), want);
}

#[test]
fn sets_offer_what_they_gained_once() {
    let mut w = World::new("gained");
    for p in ["a", "b", "c", "d", "e"] {
        w.publish(&format!("app-misc/{p}-1"), "", "", &[(p, Some("1"), 0o644)]);
    }
    let sets = w.root().join("usr/share/yoicore/repo/sets");
    fs::create_dir_all(&sets).unwrap();
    let set = |members: &str| fs::write(sets.join("desk"), members.split(' ').map(|m| format!("app-misc/{m}\n")).collect::<String>()).unwrap();
    const OFFERED: &str = "var/lib/yoi/set-members";
    w.ok(&["refresh"]);
    set("a b");
    w.ok(&["install", "@desk"]);
    assert_eq!(w.file(OFFERED).as_deref(), Some("app-misc/a\napp-misc/b\n"));
    w.ok(&["remove", "b"]);
    // The set changed in a run that did not get to its offer.
    set("a b c later");
    let text = w.ok(&["--dry-run", "update"]);
    assert!(text.contains("new in the sets you installed: c\n") && w.file("c").is_none(), "{text}");
    w.ok(&["update"]);
    assert_eq!((w.file("b"), w.file("c").as_deref()), (None, Some("1")));
    assert_eq!(w.file(OFFERED).as_deref(), Some("app-misc/a\napp-misc/b\napp-misc/c\n"));
    w.ok(&["remove", "c"]);
    assert!(!w.ok(&["update"]).contains("sets") && w.file("c").is_none());
    w.publish("app-misc/later-1", "", "", &[("later", Some("1"), 0o644)]);
    w.ok(&["update"]);
    assert!(w.file("later").is_some());

    // A system from before that list: nobody is there to say why d is missing.
    fs::remove_file(w.root().join(OFFERED)).unwrap();
    set("a d");
    let text = w.ok(&["update"]);
    assert!(text.contains("sudo yoi install d\n") && w.file("d").is_none() && w.file(OFFERED).is_none(), "{text}");
    fs::write(sets.join("other"), "app-misc/e\n").unwrap();
    w.ok(&["install", "@other"]);
    assert_eq!(w.file(OFFERED), None);
    w.ok(&["install", "d"]);
    w.ok(&["update"]);
    assert_eq!(w.file(OFFERED).as_deref(), Some("app-misc/a\napp-misc/d\napp-misc/e\n"));

    // Without its set, d counts as new when another set gains it.
    let profile = w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64");
    fs::create_dir_all(&profile).unwrap();
    fs::write(profile.join("packages"), "*app-misc/e\n").unwrap();
    w.ok(&["remove", "@desk", "d"]);
    assert_eq!(w.file(OFFERED).as_deref(), Some("app-misc/e\n"));
    fs::write(sets.join("other"), "app-misc/e\napp-misc/d\n").unwrap();
    assert!(w.ok(&["update"]).contains("new in the sets you installed: d\n") && w.file("d").is_some());
}

#[test]
fn a_set_member_that_does_not_fit_stops_no_other() {
    let mut w = World::new("nofit");
    for (p, deps) in [("tlp", "!app-misc/ppd"), ("ppd", ""), ("a", ""), ("c", ""), ("d", ""), ("e", "")] {
        w.publish(&format!("app-misc/{p}-1"), deps, "", &[(p, Some("1"), 0o644)]);
    }
    let sets = w.root().join("usr/share/yoicore/repo/sets");
    fs::create_dir_all(&sets).unwrap();
    let set = |name: &str, members: &str| fs::write(sets.join(name), members.split(' ').map(|m| format!("app-misc/{m}\n")).collect::<String>()).unwrap();
    const OFFERED: &str = "var/lib/yoi/set-members";
    set("desk", "a");
    set("more", "a");
    w.ok(&["refresh"]);
    w.ok(&["install", "@desk", "@more", "tlp"]);
    fs::remove_file(w.root().join(OFFERED)).unwrap();
    set("desk", "a ppd c d");
    set("more", "a c");
    let text = w.ok(&["update"]);
    assert!(text.contains("sudo yoi install c d\n") && text.contains("ppd of your sets cannot be installed now"), "{text}");
    let text = w.terminal("n\n", "--dry-run update");
    assert!(text.contains("though your sets have them: c, d\n"), "{text}");
    let text = w.terminal("y\n", "update");
    assert!(text.contains("not installed (new, or removed by you): c, d\n") && text.contains("Asked only once"), "{text}");
    assert!(w.file("c").is_some() && w.file("d").is_some() && w.file("ppd").is_none(), "{text}");
    assert_eq!(w.file(OFFERED).as_deref(), Some("app-misc/a\napp-misc/ppd\napp-misc/c\napp-misc/d\n"));
    // Removed by the user, perhaps: it does not come when nothing blocks it.
    w.ok(&["remove", "tlp"]);
    assert!(!w.ok(&["update"]).contains("sets") && w.file("ppd").is_none());
    // Gained now, and blocked only for now: offered later.
    w.publish("app-misc/ng-1", "", "", &[("ng", Some("1"), 0o644)]);
    w.publish("app-misc/block-1", "!app-misc/ng", "", &[("block", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "block"]);
    set("desk", "a ppd c d ng e");
    assert!(w.ok(&["update"]).contains("ng of your sets cannot be installed now") && w.file("e").is_some());
    w.ok(&["remove", "block"]);
    w.ok(&["update"]);
    assert!(w.file("ng").is_some());
}

#[test]
fn slots_blockers_sets_and_provided() {
    let mut w = World::new("slots");
    let add = |w: &mut World, cpv: &str, fields: &str| {
        let name = cpv.split('/').next_back().unwrap().to_string();
        w.publish_as(cpv, fields, &[(name.as_str(), Some("x"), 0o644)], &|m| m.to_vec())
    };
    add(&mut w, "sys-apps/base-1", "SLOT: 0");
    add(&mut w, "sys-kernel/linux-1", "SLOT: 1");
    add(&mut w, "x11-misc/notify-1", "SLOT: 0");
    add(&mut w, "x11-misc/desk-1", "SLOT: 0\nRDEPEND: x11-misc/notify app-misc/mine");
    w.ok(&["refresh"]);
    let etc = w.root().join("etc/yoi");
    fs::create_dir_all(etc.join("sets")).unwrap();
    fs::create_dir_all(etc.join("profile")).unwrap();
    fs::write(etc.join("profile/package.provided"), "app-misc/mine-3\n").unwrap();
    fs::write(etc.join("sets/work"), "@system\nx11-misc/desk\n").unwrap();
    let profile = w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64");
    fs::create_dir_all(&profile).unwrap();
    fs::write(profile.join("packages"), "*sys-apps/base\n*sys-kernel/linux\n").unwrap();
    // umask 077 of a careful root must not hide the database from users.
    let out = Command::new("sh").args(["-c", "umask 077; exec \"$@\"", "sh", env!("CARGO_BIN_EXE_yoi"), "--root"]).arg(w.root())
        .args(["--yes", "--unverified", "install", "@work"]).env("YOI_BINHOST", format!("file://{}", w.dir.join("binhost").display()))
        .output().unwrap();
    assert!(out.status.success(), "{}", String::from_utf8_lossy(&out.stderr));
    assert_eq!(w.ok(&["list"]).lines().count(), 4);
    let mode = |p: &str| std::os::unix::fs::PermissionsExt::mode(&fs::metadata(w.root().join(p)).unwrap().permissions()) & 0o777;
    assert_eq!((mode("var/db/pkg/sys-apps/base-1"), mode("var/db/pkg/sys-apps/base-1/SLOT")), (0o755, 0o644));

    add(&mut w, "sys-kernel/linux-2", "SLOT: 2");
    add(&mut w, "x11-misc/notify-ng-1", "SLOT: 0\nRDEPEND: !x11-misc/notify");
    add(&mut w, "x11-misc/desk-2", "SLOT: 0\nRDEPEND: x11-misc/notify-ng");
    let text = w.ok(&["update"]);
    assert!(text.contains("x11-misc/notify-1  (blocked by x11-misc/notify-ng-1)"), "{text}");
    assert_eq!(w.ok(&["list"]), "sys-apps/base 1\nsys-kernel/linux 1\nsys-kernel/linux 2\nx11-misc/desk 2\nx11-misc/notify-ng 1\n");
    assert!(w.file("notify-1").is_none());
    assert_eq!(w.ok(&["unneeded"]), "sys-kernel/linux-1\n");
    let text = w.ok(&["remove", "--unneeded", "@work"]);
    assert!(text.find("removing x11-misc/desk-2").unwrap() < text.find("removing x11-misc/notify-ng-1").unwrap(), "{text}");
}

#[test]
fn a_package_under_a_wrong_name_stops_everything() {
    // Signed, but offered as another package: known before the first install.
    let mut w = World::new("name");
    w.publish("app-misc/first-1", "", "", &[("first", Some("1"), 0o644)]);
    w.publish("app-misc/second-1", "app-misc/first", "", &[("second", Some("2"), 0o644)]);
    let index = w.dir.join("binhost/Packages");
    let text = fs::read_to_string(&index).unwrap().replace("CPV: app-misc/second-1", "CPV: app-misc/other-1");
    fs::write(&index, text).unwrap();
    w.ok(&["refresh"]);
    let (ok, text) = w.yoi(&["install", "other"]);
    assert!(!ok && text.contains("nothing was installed, because app-misc/other-1 is app-misc/second-1 under a wrong name"), "{text}");
    assert!(w.file("first").is_none() && w.file("second").is_none());
}

#[test]
fn signed_package_lists() {
    let mut w = World::new("lists");
    let key = testkey::generate("yoiCore test <test@yoicore.invalid>");
    let keyring = w.dir.join("keyring.asc");
    fs::write(&keyring, testkey::armored_public(&key)).unwrap();
    let bin = w.dir.join("binhost");
    let list = |cpv: &str, time: u32| {
        fs::read_to_string(bin.join("Packages")).unwrap().replace("app-misc/a-1", cpv)
            .replace("VERSION: 0", &format!("TIMESTAMP: {time}\nVERSION: 0\nYOI_RELEASE: binhost"))
    };
    w.publish("app-misc/a-1", "", "", &[("a", Some("1"), 0o644)]);
    let (one, two) = (list("app-misc/a-1", 10), list("app-misc/a-2", 20));
    let put = |text: &str, signature: Option<Vec<u8>>| {
        fs::write(bin.join("Packages"), text).unwrap();
        let _ = fs::remove_file(bin.join("Packages.asc"));
        if let Some(s) = signature {
            fs::write(bin.join("Packages.asc"), s).unwrap();
        }
    };
    let sign = |text: &str| Some(testkey::detached(&key, text.as_bytes()));
    let run = |args: &[&str]| {
        let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(w.root()).args(args)
            .env("YOI_BINHOST", format!("file://{}", bin.display())).env("YOI_KEYRING", &keyring).output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stdout).into_owned() + &String::from_utf8_lossy(&out.stderr))
    };
    let (ok, text) = run(&["refresh"]);
    assert!(!ok && text.contains("it is not signed"), "{text}");
    put(&two, sign(&two));
    let (ok, text) = run(&["refresh"]);
    assert!(ok && !text.contains("not signed"), "{text}");
    // Older, unsigned or altered: refused, and the good list stays in use.
    for (text, signature, why) in [(&one, sign(&one), "older"), (&one, None, "not signed"), (&one, sign(&two), "altered")] {
        put(text, signature);
        for _ in 0..2 {
            let (ok, text) = run(&["refresh"]);
            assert!(!ok && text.contains(why), "{text}");
            assert!(run(&["info", "a"]).1.contains("Version     : 2"));
        }
    }
    // The user's choice, forgotten by the next run.
    assert!(run(&["--unverified", "refresh"]).0);
    assert!(run(&["info", "a"]).1.contains("Version     : 1"));
    assert!(!run(&["refresh"]).0);
}

#[test]
fn all_lists_in_one_download() {
    let w = World::new("bundle");
    let key = testkey::generate("yoiCore test <test@yoicore.invalid>");
    let keyring = w.dir.join("keyring.asc");
    fs::write(&keyring, testkey::armored_public(&key)).unwrap();
    let names = ["packages-1", "packages-2", "packages-3", "packages-4"];
    let list = |name: &str, time: u32| {
        format!("TIMESTAMP: {time}\nYOI_RELEASE: {name}\n\nCPV: app-misc/{name}x-{time}\nSLOT: 0\n").into_bytes()
    };
    let sign = |text: &[u8]| testkey::detached(&key, text);
    let sums = |time: u32| {
        let line = |n: &&str| format!("{}  {n}\n", yoi2::merge::hex(&sha2::Sha256::digest(list(n, time))));
        fs::write(w.dir.join("packages-1/Packages.sums"), names.iter().map(line).collect::<String>()).unwrap();
    };
    let bundle = |time: u32, sign: &dyn Fn(&[u8]) -> Vec<u8>| {
        let mut t = tar::Builder::new(Vec::new());
        for n in names {
            for (file, data) in [("Packages", list(n, time)), ("Packages.asc", sign(&list(n, time)))] {
                let mut h = tar::Header::new_gnu();
                h.set_size(data.len() as u64);
                t.append_data(&mut h, format!("{n}/{file}"), &data[..]).unwrap();
            }
        }
        fs::write(w.dir.join("packages-1/Packages.tar.zst"), zstd::encode_all(&t.into_inner().unwrap()[..], 3).unwrap()).unwrap();
    };
    let releases = |time: u32, sign: &dyn Fn(&[u8]) -> Vec<u8>| {
        for n in names {
            fs::write(w.dir.join(n).join("Packages"), list(n, time)).unwrap();
            fs::write(w.dir.join(n).join("Packages.asc"), sign(&list(n, time))).unwrap();
        }
    };
    let refresh = || {
        let uris: Vec<String> = names.iter().map(|n| format!("file://{}", w.dir.join(n).display())).collect();
        let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("--root").arg(w.root()).arg("refresh")
            .env("YOI_BINHOST", uris.join(" ")).env("YOI_KEYRING", &keyring).output().unwrap();
        (out.status.success(), String::from_utf8_lossy(&out.stderr).into_owned(), w.ok(&["search", "x"]))
    };
    for n in names {
        fs::create_dir_all(w.dir.join(n)).unwrap();
    }
    let has = |time: u32| {
        let (ok, err, found) = refresh();
        assert!(ok, "{err}");
        assert_eq!(found, names.iter().map(|n| format!("app-misc/{n}x {time}\n")).collect::<String>());
    };
    // The first time, then as an update; the releases have nothing else.
    for time in [1, 2] {
        sums(time);
        bundle(time, &sign);
        has(time);
    }
    // Older than the lists of now.
    sums(3);
    releases(3, &sign);
    has(3);
    // A bad signature in it: the releases decide.
    sums(4);
    bundle(4, &|_| sign(b"other"));
    releases(4, &sign);
    has(4);
    // While lists are being replaced nothing says that it is current.
    fs::write(w.dir.join("packages-1/Packages.sums"), "being replaced\n").unwrap();
    bundle(5, &sign);
    has(4);
    // Nobody can offer an altered or an older list this way.
    let wrong = |_: &[u8]| sign(b"other");
    for (time, sign, why) in [(5, &wrong as &dyn Fn(&[u8]) -> Vec<u8>, "altered"), (1, &sign, "older")] {
        sums(time);
        bundle(time, sign);
        releases(time, sign);
        let (ok, err, found) = refresh();
        assert!(!ok && err.contains(why) && found.contains("packages-1x 4"), "{err}");
    }
}

#[test]
fn an_old_system_loses_its_recipes() {
    let mut w = World::new("tidy");
    w.publish("app-misc/hello-1", "", "", &[("hello", Some("x"), 0o644)]);
    let old = |f: &str| w.root().join(f);
    let files = ["var/db/repos/yoicore/.git/HEAD", "etc/portage/repos.conf/yoicore.conf", "usr/bin/ebuild", "usr/sbin/env-update"];
    for f in files {
        fs::create_dir_all(old(f).parent().unwrap()).unwrap();
        fs::write(old(f), "#!/bin/sh\n# Until the next yoi update.\n").unwrap();
    }
    fs::write(old("usr/sbin/env-update"), "someone's own").unwrap();
    // Not before the package that replaces them is there.
    assert!(!w.ok(&["update"]).contains("recipes") && old(files[0]).exists());
    fs::create_dir_all(old("usr/share/yoicore/repo/sets")).unwrap();
    assert!(w.ok(&["update"]).contains("removing the recipes"));
    assert_eq!(files.map(|f| old(f).exists()), [false, false, false, true]);
    assert!(!old("var/db/repos/yoicore").exists());
    assert!(!w.ok(&["update"]).contains("recipes"));
}

/// An older yoi needs the old name of the engine; the new package replaces it all the same (C140).
#[test]
fn a_new_name_beside_the_old_one() {
    let mut w = World::new("both-names");
    let profiles = w.root().join("usr/share/yoicore/repo/profiles");
    fs::create_dir_all(profiles.join("yoicore/amd64")).unwrap();
    fs::write(profiles.join("yoicore/amd64/packages"), "*a/new\n").unwrap();
    w.publish("a/old-1", "", "", &[("engine", Some("1"), 0o755)]);
    w.publish("a/user-1", "|| ( a/new a/old )", "", &[("user", Some("1"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "user"]);
    w.publish("a/new-2", "!a/old", "", &[("engine", Some("2"), 0o755)]);
    // A yoi, or a list, that does not know the rename: the old one stays and works.
    let text = w.ok(&["update"]);
    assert!(text.contains("everything is up to date") && !text.contains("left out"), "{text}");
    fs::write(profiles.join("moves"), "move a/old a/new\n").unwrap();
    assert_eq!(w.ok(&["unneeded"]), "");
    let text = w.ok(&["update"]);
    assert!(text.contains("a/new-2  (was 1)"), "{text}");
    assert_eq!(w.ok(&["list"]), "a/new 2\na/user 1\n");
    assert_eq!(w.file("engine").as_deref(), Some("2"));
    assert!(w.ok(&["update"]).contains("everything is up to date"));
    assert!(!w.ok(&["search", "a/"]).contains("a/old"));
    w.ok(&["check"]);
}

/// C140: both places are read, and one update moves what is the user's.
#[test]
fn settings_move_to_etc_yoi() {
    let mut w = World::new("places");
    w.publish("app-misc/hello-1", "", "", &[("hello", Some("x"), 0o644)]);
    w.publish("app-admin/yoi-engine-1", "", "", &[("engine", Some("x"), 0o644)]);
    w.publish("acct-group/portage-0", "", "", &[("group", Some("x"), 0o644)]);
    w.publish("acct-user/portage-0", "acct-group/portage", "", &[("user", Some("x"), 0o644)]);
    let root = w.root();
    let put = |f: &str, text: &str| {
        fs::create_dir_all(root.join(f).parent().unwrap()).unwrap();
        fs::write(root.join(f), text).unwrap();
    };
    put("usr/share/yoicore/repo/sets/x", "");
    put("etc/portage/binrepos.conf/yoicore.conf", "[a]\n# Moved to /etc/yoi: x\n");
    put("etc/portage/binrepos.conf/._cfg0000_yoicore.conf", "");
    put("etc/portage/binrepos.conf/mine.conf", "[mine]\n");
    put("etc/portage/make.conf/90-local.conf", "CONFIG_PROTECT=\"/srv\"\n");
    put("etc/portage/package.use/mine", "a/b c\n");
    put("etc/portage/sets/work", "app-misc/hello\n");
    put("etc/portage/gnupg/pubring.kbx", "");
    put("var/lib/portage/world", "app-misc/other\n");
    put("var/lib/portage/world_sets", "");
    put("var/log/portage/elog/summary.log", "log");
    w.ok(&["install", "acct-user/portage"]);
    put("var/lib/portage/world", "app-misc/other\n");
    fs::remove_file(root.join("var/lib/yoi/world")).unwrap();
    w.ok(&["install", "@work", "app-admin/yoi-engine"]);
    assert_eq!(w.file("var/lib/yoi/world").as_deref(), Some("app-misc/other\napp-admin/yoi-engine\n"));
    // Not before the package with the new list is there.
    w.ok(&["update"]);
    assert!(root.join("etc/portage/gnupg").exists());
    put("etc/yoi/binrepos.conf/yoicore.conf", "[new]\n");
    assert!(w.ok(&["update"]).contains("your settings are in /etc/yoi now"));
    for gone in ["etc/portage", "var/lib/portage", "var/log/portage", "etc/yoi/gnupg", "etc/yoi/old/gnupg"] {
        assert!(!root.join(gone).exists(), "{gone}");
    }
    for (f, text) in [
        ("etc/yoi/binrepos.conf/yoicore.conf", "[new]\n"),
        ("etc/yoi/binrepos.conf/mine.conf", "[mine]\n"),
        ("etc/yoi/make.conf/90-local.conf", "CONFIG_PROTECT=\"/srv\"\n"),
        ("etc/yoi/old/package.use/mine", "a/b c\n"),
        ("etc/yoi/sets/work", "app-misc/hello\n"),
        ("var/lib/yoi/world", "app-misc/other\napp-admin/yoi-engine\n"),
        ("var/log/yoi/elog/summary.log", "log"),
    ] {
        assert_eq!(w.file(f).as_deref(), Some(text), "{f}");
    }
    assert_eq!(w.ok(&["list"]), "app-admin/yoi-engine 1\napp-misc/hello 1\n");
    assert!(!w.ok(&["update"]).contains("settings"));
}

#[test]
fn a_repair_and_an_advice_name_the_slot() {
    let mut w = World::new("slots-named");
    let publish = |w: &mut World, version: &str, slot: &str, file: &str| {
        w.publish_as(&format!("app-misc/p-{version}"), &format!("SLOT: {slot}"), &[(file, Some(version), 0o644)], &|m| m.to_vec());
        w.ok(&["refresh"]);
    };
    publish(&mut w, "1", "1/7", "p1");
    publish(&mut w, "2", "2", "p2");
    w.ok(&["install", "app-misc/p:1", "app-misc/p:2"]);
    let repair = |w: &World| {
        let entry = w.root().join("var/db/pkg/app-misc/p-1");
        fs::write(entry.join("x"), [0; 4]).and_then(|_| fs::rename(entry.join("x"), entry.join("SLOT"))).unwrap();
        let text = w.yoi(&["update"]).1;
        assert!(text.contains("app-misc/p-1\n") && text.ends_with("install app-misc/p:1\n"), "{text}");
        w.ok(&["--reinstall", "install", "app-misc/p:1"]);
        w.ok(&["check"]);
    };
    repair(&w);
    // The list has only a later version of that slot.
    w.entries.remove(0);
    publish(&mut w, "1.1", "1/8", "p1");
    repair(&w);
    assert!(!w.root().join("var/db/pkg/app-misc/p-1").exists());
    assert_eq!((w.file("p1").as_deref(), w.file("p2").as_deref()), (Some("1.1"), Some("2")));
    publish(&mut w, "2.1", "2", "p1");
    let text = w.yoi(&["update"]).1;
    assert!(text.contains("sudo yoi remove app-misc/p:1\n"), "{text}");
}

#[test]
fn what_was_asked_for_stays_when_another_fails() {
    let mut w = World::new("halfasked");
    w.publish("app-misc/zed-1", "", "Z", &[("usr", D, 0), ("usr/zed", Some("1"), 0o644)]);
    w.publish("app-misc/gimp-1", "", "G", &[("usr", D, 0), ("usr/gimp", Some("1"), 0o644)]);
    w.publish("app-misc/other-1", "", "O", &[("usr", D, 0), ("usr/zed", Some("2"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "zed"]);
    assert!(!w.yoi(&["install", "gimp", "other"]).0);
    let world = w.file("var/lib/yoi/world").unwrap();
    assert!(world.contains("app-misc/gimp") && !world.contains("app-misc/other"), "{world}");
}

#[test]
fn a_blocker_stays_when_the_new_package_collides() {
    let mut w = World::new("blockstays");
    w.publish("app-misc/old-1", "", "Old", &[("usr", D, 0), ("usr/old", Some("x"), 0o644)]);
    w.publish("app-misc/app-1", "|| ( app-misc/old app-misc/new )", "App", &[("usr", D, 0), ("usr/app", Some("x"), 0o644)]);
    w.publish("app-misc/zed-1", "", "Z", &[("usr", D, 0), ("usr/zed", Some("1"), 0o644)]);
    w.publish("app-misc/new-1", "!!app-misc/old", "N", &[("usr", D, 0), ("usr/zed", Some("2"), 0o644)]);
    w.ok(&["refresh"]);
    w.ok(&["install", "old", "app", "zed"]);
    let (ok, text) = w.yoi(&["install", "new"]);
    assert!(!ok && w.file("usr/old").is_some(), "{text}");
}

#[test]
fn settings_move_to_another_package() {
    let (conf, none) = (|v| [("etc", D, 0), ("etc/f.conf", Some(v), 0o644)], [("etc", D, 0)]);
    for edited in [false, true] {
        let mut w = World::new(if edited { "confedit" } else { "confmove" });
        w.publish("app-misc/aaa-1", "", "A", &none);
        w.publish("app-misc/bbb-1", "", "B", &conf("v1"));
        w.ok(&["refresh"]);
        w.ok(&["install", "aaa", "bbb"]);
        if edited {
            fs::write(w.root().join("etc/f.conf"), "mine").unwrap();
        }
        w.publish("app-misc/aaa-2", "", "A", &conf("v2"));
        w.publish("app-misc/bbb-2", "", "B", &none);
        w.ok(&["refresh"]);
        w.ok(&["update"]);
        assert_eq!(w.file("etc/f.conf").unwrap(), if edited { "mine" } else { "v2" });
        assert_eq!(w.file("etc/._cfg0000_f.conf").is_some(), edited);
    }
}

#[test]
fn an_argument_that_is_not_utf8_is_refused() {
    use std::os::unix::ffi::OsStrExt;
    let out = Command::new(env!("CARGO_BIN_EXE_yoi")).arg("search").arg(std::ffi::OsStr::from_bytes(b"c\xe9")).output().unwrap();
    assert_eq!(out.status.code(), Some(2), "{}", String::from_utf8_lossy(&out.stderr));
}

#[test]
fn wrong_words_get_a_short_answer() {
    let w = World::new("wrongwords");
    for (args, want) in [
        (&["uninstall", "vlc"][..], "Did you mean remove?"),
        (&["upgrade"], "Did you mean update?"),
        (&["autoremove"], "Did you mean remove --unneeded?"),
        (&["search"], "search needs a word"),
        (&["-S", "vlc"], "unknown option -S (see yoi --help)"),
    ] {
        let (ok, text) = w.yoi(args);
        assert!(!ok && text.contains(want) && text.lines().count() == 1, "{args:?}: {text}");
    }
}

#[test]
fn a_python_module_is_not_the_program() {
    let mut w = World::new("sidenote");
    w.publish("dev-python/steam-1", "", "A module", &[]);
    w.publish("app-misc/game-1", "", "A game", &[]);
    w.ok(&["refresh"]);
    assert!(w.ok(&["--dry-run", "install", "steam"]).contains("note: steam is dev-python/steam here"));
    assert!(!w.ok(&["--dry-run", "install", "game"]).contains("flatpak search"));
    assert!(!w.ok(&["--dry-run", "install", "dev-python/steam"]).contains("flatpak search"));
}

#[test]
fn the_server_that_can_read_the_database_stays() {
    let mut w = World::new("olddatabase");
    w.publish_as("dev-db/postgresql-18.1", "SLOT: 18", &[], &|m| m.to_vec());
    w.ok(&["refresh"]);
    w.ok(&["install", "postgresql"]);
    let data = w.root().join("var/lib/postgresql/18/data");
    fs::create_dir_all(&data).unwrap();
    let profile = w.root().join("usr/share/yoicore/repo/profiles/yoicore/amd64");
    fs::create_dir_all(&profile).unwrap();
    fs::write(profile.join("packages"), "*sys-apps/base\n").unwrap();
    w.publish_as("dev-db/postgresql-19.1", "SLOT: 19", &[], &|m| m.to_vec());
    w.ok(&["refresh"]);
    w.ok(&["install", "postgresql"]);
    assert_eq!(w.ok(&["unneeded"]), "");
    w.ok(&["remove", "--unneeded"]);
    assert!(w.ok(&["list"]).contains("18.1"));
    fs::remove_dir_all(&data).unwrap();
    assert_eq!(w.ok(&["unneeded"]), "dev-db/postgresql-18.1\n");
}
