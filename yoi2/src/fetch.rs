// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The binhost: where it is (Portage's binrepos.conf), downloading the
//! index and the packages in parallel, and checking what was downloaded.

use crate::index::Pkg;
use crate::merge::hex;
use std::fs;
use std::io::{self, Read};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;
use std::time::Duration;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Repo {
    pub name: String,
    pub uri: String,
    pub verify_signature: bool,
}

/// Reads `ROOT/etc/portage/binrepos.conf` (a file or a directory of
/// `*.conf` files). `YOI_BINHOST` (URIs separated by spaces) overrides it,
/// for tests and mirrors. Signatures are checked unless a repository says no.
pub fn binrepos(root: &Path) -> io::Result<Vec<Repo>> {
    if let Ok(uris) = std::env::var("YOI_BINHOST") {
        return Ok(uris
            .split_whitespace()
            .map(|u| Repo { name: "env".into(), uri: u.trim_end_matches('/').into(), verify_signature: true })
            .collect());
    }
    let base = root.join("etc/portage/binrepos.conf");
    let mut files = Vec::new();
    if base.is_dir() {
        for e in fs::read_dir(&base)? {
            let p = e?.path();
            if p.extension().is_some_and(|x| x == "conf") {
                files.push(p);
            }
        }
        files.sort();
    } else if base.is_file() {
        files.push(base);
    }
    let mut repos = Vec::new();
    for f in files {
        parse_binrepos(&fs::read_to_string(&f)?, &mut repos);
    }
    Ok(repos)
}

fn parse_binrepos(text: &str, repos: &mut Vec<Repo>) {
    for line in text.lines() {
        let line = line.split('#').next().unwrap_or("").trim();
        if let Some(name) = line.strip_prefix('[').and_then(|l| l.strip_suffix(']')) {
            repos.push(Repo { name: name.into(), uri: String::new(), verify_signature: true });
        } else if let (Some((k, v)), Some(r)) = (line.split_once('='), repos.last_mut()) {
            match k.trim() {
                "sync-uri" => r.uri = v.trim().trim_end_matches('/').to_string(),
                "verify-signature" => r.verify_signature = !matches!(v.trim().to_lowercase().as_str(), "false" | "no"),
                _ => {}
            }
        }
    }
    repos.retain(|r| !r.uri.is_empty());
}

pub struct Client {
    agent: ureq::Agent,
}

impl Default for Client {
    fn default() -> Self {
        Self::new()
    }
}

impl Client {
    pub fn new() -> Client {
        let tls = ureq::tls::TlsConfig::builder()
            .root_certs(ureq::tls::RootCerts::PlatformVerifier)
            .build();
        let agent = ureq::Agent::config_builder()
            .tls_config(tls)
            .proxy(ureq::Proxy::try_from_env())
            .timeout_connect(Some(Duration::from_secs(20)))
            .user_agent(concat!("yoi/", env!("CARGO_PKG_VERSION")))
            .build()
            .new_agent();
        Client { agent }
    }

    /// Copies `uri` (http, https or file) of about `size` bytes to `dest`
    /// through `dest.part`. A missing file is `ErrorKind::NotFound`.
    pub fn download(&self, uri: &str, dest: &Path, size: u64) -> io::Result<()> {
        self.fetch(uri, dest, size, None).map(|_| ())
    }

    /// Downloads a package list unless the copy at `dest` is still current;
    /// returns whether it changed. `dest.etag` remembers which one it is.
    pub fn refresh(&self, uri: &str, dest: &Path) -> io::Result<bool> {
        let tag_file = dest.with_extension("etag");
        let known = fs::read_to_string(&tag_file).ok().filter(|_| dest.exists());
        let tag = known.as_deref().and_then(|t| t.strip_prefix(uri)?.strip_prefix('\n'));
        let Some(new) = self.fetch(uri, dest, 0, tag)? else { return Ok(false) };
        if new.is_empty() {
            let _ = fs::remove_file(&tag_file);
        } else {
            fs::write(&tag_file, format!("{uri}\n{new}"))?;
        }
        Ok(true)
    }

    /// The ETag of what was downloaded; `None`: the server says that `tag`
    /// is still current.
    fn fetch(&self, uri: &str, dest: &Path, size: u64, tag: Option<&str>) -> io::Result<Option<String>> {
        let part = dest.with_extension("part");
        if let Some(parent) = dest.parent() {
            fs::create_dir_all(parent)?;
        }
        let mut etag = String::new();
        let mut body: Box<dyn Read> = if let Some(path) = uri.strip_prefix("file://") {
            Box::new(fs::File::open(path).map_err(|e| io::Error::new(e.kind(), format!("{uri}: {e}")))?)
        } else {
            // The whole body has a time limit: a big package on a slow line
            // (20 kB/s) must still fit.
            let limit = Duration::from_secs(600 + size / 20_000);
            let mut req = self.agent.get(uri).config().timeout_recv_body(Some(limit)).build();
            if let Some(t) = tag {
                req = req.header("If-None-Match", t);
            }
            let resp = req.call().map_err(|e| match e {
                ureq::Error::StatusCode(404) => io::Error::new(io::ErrorKind::NotFound, format!("{uri}: not found")),
                e => io::Error::other(format!("{uri}: {e}")),
            })?;
            if resp.status() == 304 {
                return Ok(None);
            }
            if let Some(t) = resp.headers().get("etag").and_then(|t| t.to_str().ok()) {
                etag = t.to_string();
            }
            Box::new(resp.into_body().into_reader())
        };
        let mut out = fs::File::create(&part)?;
        io::copy(&mut body, &mut out).inspect_err(|_| {
            let _ = fs::remove_file(&part);
        })?;
        drop(out);
        fs::rename(&part, dest)?;
        Ok(Some(etag))
    }
}

/// Checks size and the strongest checksum the index gives.
pub fn verify(path: &Path, p: &Pkg) -> io::Result<()> {
    let meta = fs::metadata(path)?;
    if p.size != 0 && meta.len() != p.size {
        return Err(io::Error::other(format!(
            "{}: size {} instead of {}",
            p.cpv,
            meta.len(),
            p.size
        )));
    }
    let (name, want, got) = if !p.sha512.is_empty() {
        ("SHA512", &p.sha512, hash_file::<sha2::Sha512>(path)?)
    } else if !p.blake2b.is_empty() {
        ("BLAKE2B", &p.blake2b, hash_file::<blake2::Blake2b512>(path)?)
    } else if !p.sha1.is_empty() {
        ("SHA1", &p.sha1, hash_file::<sha1::Sha1>(path)?)
    } else if !p.md5.is_empty() {
        ("MD5", &p.md5, hash_file::<md5::Md5>(path)?)
    } else {
        return Err(io::Error::other(format!("{}: the index gives no checksum", p.cpv)));
    };
    if !got.eq_ignore_ascii_case(want) {
        return Err(io::Error::other(format!("{}: {name} mismatch, download damaged", p.cpv)));
    }
    Ok(())
}

fn hash_file<D: sha2::Digest>(path: &Path) -> io::Result<String> {
    let mut f = fs::File::open(path)?;
    let mut h = D::new();
    let mut buf = vec![0u8; 1 << 17];
    loop {
        let n = f.read(&mut buf)?;
        if n == 0 {
            break;
        }
        h.update(&buf[..n]);
    }
    Ok(hex(&h.finalize()))
}

/// One package to fetch: its URL and where it goes in the cache.
pub struct Job<'a> {
    pub pkg: &'a Pkg,
    pub url: String,
    pub dest: PathBuf,
}

/// Downloads and checks every job, `jobs` at a time. Packages already in
/// the cache with the right checksum are not downloaded again.
pub fn fetch_all(client: &Client, list: &[Job], jobs: usize, quiet: bool) -> Vec<String> {
    let next = Mutex::new(0usize);
    let done = AtomicUsize::new(0);
    let errors = Mutex::new(Vec::new());
    std::thread::scope(|s| {
        for _ in 0..jobs.max(1).min(list.len().max(1)) {
            s.spawn(|| loop {
                let i = {
                    let mut n = next.lock().unwrap();
                    *n += 1;
                    *n - 1
                };
                let Some(job) = list.get(i) else { break };
                if job.dest.exists() && verify(&job.dest, job.pkg).is_ok() {
                    done.fetch_add(1, Ordering::Relaxed);
                    continue;
                }
                let get = || {
                    client.download(&job.url, &job.dest, job.pkg.size).and_then(|_| verify(&job.dest, job.pkg))
                };
                let mut r = get();
                for wait in [1, 4] {
                    match &r {
                        // A cut line or a busy server; the rest will not change.
                        Err(e) if e.kind() == io::ErrorKind::Other && !job.url.starts_with("file:") => {
                            std::thread::sleep(Duration::from_secs(wait));
                            r = get();
                        }
                        _ => break,
                    }
                }
                let n = done.fetch_add(1, Ordering::Relaxed) + 1;
                match r {
                    Ok(()) if !quiet => crate::say!("  ({n}/{}) downloaded {}", list.len(), job.pkg.cpv),
                    Ok(()) => {}
                    Err(e) => {
                        let _ = fs::remove_file(&job.dest);
                        errors.lock().unwrap().push(e.to_string());
                    }
                }
            });
        }
    });
    errors.into_inner().unwrap()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_binrepos() {
        let mut repos = Vec::new();
        parse_binrepos(
            "# comment\n[yoicore]\nsync-uri = https://example.org/packages/ # x\npriority = 10\nverify-signature = true\n[empty]\n",
            &mut repos,
        );
        assert_eq!(
            repos,
            [Repo {
                name: "yoicore".into(),
                uri: "https://example.org/packages".into(),
                verify_signature: true
            }]
        );
        // Only a clear "no" turns the check off.
        for (line, want) in [("", true), ("verify-signature = yes", true), ("verify-signature = False", false)] {
            let mut repos = Vec::new();
            parse_binrepos(&format!("[a]\nsync-uri = file:///x\n{line}\n"), &mut repos);
            assert_eq!(repos[0].verify_signature, want, "{line}");
        }
    }

    #[test]
    fn reads_the_shipped_binrepos() {
        let file = "../config/client/etc/portage/binrepos.conf/yoicore.conf";
        let Ok(text) = fs::read_to_string(file) else { return }; // built from a release archive
        let mut repos = Vec::new();
        parse_binrepos(&text, &mut repos);
        assert!(repos.len() >= 28 && repos.iter().all(|r| r.verify_signature));
        assert!(repos[27].uri.ends_with("/packages-28"), "{}", repos[27].uri);
    }

    #[test]
    fn a_list_that_did_not_change_is_not_downloaded_again() {
        use std::io::{BufRead, BufReader, Write};
        let server = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let base = format!("http://{}", server.local_addr().unwrap());
        let asked = std::thread::spawn(move || {
            let answers = ["200 OK\r\nETag: \"one\"", "304 Not Modified", "200 OK\r\nETag: \"two\"", "404 Not Found"];
            answers.map(|a| {
                let (mut c, _) = server.accept().unwrap();
                let tag = BufReader::new(&c)
                    .lines()
                    .map_while(|l| l.ok().filter(|l| !l.is_empty()))
                    .find_map(|l| l.to_lowercase().strip_prefix("if-none-match: ").map(str::to_string));
                let body = if a.starts_with("200") { "list" } else { "" };
                write!(c, "HTTP/1.1 {a}\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{body}", body.len()).unwrap();
                tag
            })
        });
        let dir = std::env::temp_dir().join(format!("yoi2-etag-{}", std::process::id()));
        // No proxy: the server is this test.
        let client = Client { agent: ureq::Agent::config_builder().proxy(None).build().new_agent() };
        let (uri, dest) = (format!("{base}/Packages"), dir.join("Packages"));
        assert!(client.refresh(&uri, &dest).unwrap());
        assert!(!client.refresh(&uri, &dest).unwrap());
        assert_eq!(fs::read(&dest).unwrap(), b"list");
        assert!(client.refresh(&uri, &dest).unwrap());
        assert_eq!(client.refresh(&uri, &dest).unwrap_err().kind(), io::ErrorKind::NotFound);
        let one = Some("\"one\"".to_string());
        assert_eq!(asked.join().unwrap(), [None, one.clone(), one, Some("\"two\"".into())]);
        fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn file_download_and_checksums() {
        let dir = std::env::temp_dir().join(format!("yoi2-fetch-{}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        let src = dir.join("src.gpkg.tar");
        fs::write(&src, b"payload").unwrap();
        let mut p = Pkg::default();
        p.set("CPV", "dev-libs/foo-1");
        p.set("SIZE", "7");
        p.set("SHA1", &hash_file::<sha1::Sha1>(&src).unwrap());
        let jobs = [Job { pkg: &p, url: format!("file://{}", src.display()), dest: dir.join("cache/a") }];
        assert!(fetch_all(&Client::new(), &jobs, 4, true).is_empty());
        assert_eq!(fs::read(dir.join("cache/a")).unwrap(), b"payload");
        p.set("SHA1", "00");
        let jobs = [Job { pkg: &p, url: format!("file://{}", src.display()), dest: dir.join("cache/b") }];
        let errs = fetch_all(&Client::new(), &jobs, 4, true);
        assert!(errs[0].contains("SHA1 mismatch"), "{errs:?}");
        assert!(!dir.join("cache/b").exists());
        p.set("SIZE", "8");
        assert!(verify(&src, &p).unwrap_err().to_string().contains("size 7 instead of 8"));
        fs::remove_dir_all(dir).unwrap();
    }
}
