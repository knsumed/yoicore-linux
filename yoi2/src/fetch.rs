// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The binhost: where it is (Portage's binrepos.conf), downloading the
//! index and the packages in parallel, and checking what was downloaded.

use crate::index::Pkg;
use crate::merge::hex;
use std::fs;
use std::io::{self, Read, Write};
use std::path::{Path, PathBuf};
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
/// for tests and mirrors.
pub fn binrepos(root: &Path) -> io::Result<Vec<Repo>> {
    if let Ok(uris) = std::env::var("YOI_BINHOST") {
        return Ok(uris
            .split_whitespace()
            .map(|u| Repo { name: "env".into(), uri: u.trim_end_matches('/').into(), verify_signature: false })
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
            repos.push(Repo { name: name.into(), uri: String::new(), verify_signature: false });
        } else if let (Some((k, v)), Some(r)) = (line.split_once('='), repos.last_mut()) {
            match k.trim() {
                "sync-uri" => r.uri = v.trim().trim_end_matches('/').to_string(),
                "verify-signature" => r.verify_signature = v.trim() == "true",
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
            .timeout_recv_body(Some(Duration::from_secs(600)))
            .user_agent(concat!("yoi/", env!("CARGO_PKG_VERSION")))
            .build()
            .new_agent();
        Client { agent }
    }

    /// Copies `uri` (http, https or file) to `dest` through `dest.part`.
    pub fn download(&self, uri: &str, dest: &Path) -> io::Result<u64> {
        let part = dest.with_extension("part");
        if let Some(parent) = dest.parent() {
            fs::create_dir_all(parent)?;
        }
        let mut out = fs::File::create(&part)?;
        let n = if let Some(path) = uri.strip_prefix("file://") {
            io::copy(&mut fs::File::open(path)?, &mut out)?
        } else {
            let resp = self
                .agent
                .get(uri)
                .call()
                .map_err(|e| io::Error::other(format!("{uri}: {e}")))?;
            let mut body = resp.into_body();
            io::copy(&mut body.as_reader(), &mut out)?
        };
        out.flush()?;
        drop(out);
        fs::rename(&part, dest)?;
        Ok(n)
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
                    continue;
                }
                let r = client
                    .download(&job.url, &job.dest)
                    .and_then(|_| verify(&job.dest, job.pkg));
                match r {
                    Ok(()) if !quiet => println!("  downloaded {}", job.pkg.cpv),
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
