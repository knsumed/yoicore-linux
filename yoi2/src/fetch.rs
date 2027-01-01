// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The binhost: where it is (binrepos.conf), downloading the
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

/// Reads `ROOT/etc/yoi/binrepos.conf` (a file or a directory of `*.conf`
/// files), and what is only in its old place. `YOI_BINHOST` (URIs separated by spaces) overrides it,
/// for tests and mirrors. Signatures are checked unless a repository says no.
pub fn binrepos(root: &Path) -> io::Result<Vec<Repo>> {
    if let Ok(uris) = std::env::var("YOI_BINHOST") {
        return Ok(uris
            .split_whitespace()
            .map(|u| Repo { name: "env".into(), uri: u.trim_end_matches('/').into(), verify_signature: true })
            .collect());
    }
    let mut files: Vec<PathBuf> = Vec::new();
    for base in ["etc/yoi/binrepos.conf", "etc/portage/binrepos.conf"].map(|b| root.join(b)) {
        if base.is_dir() {
            for e in fs::read_dir(&base)? {
                let e = e?;
                let p = e.path();
                // "._cfg0000_x.conf" waits for the user's decision: not in use.
                let waits = e.file_name().to_string_lossy().starts_with('.');
                let new = !files.iter().any(|f| f.file_name() == p.file_name());
                if !waits && new && p.extension().is_some_and(|x| x == "conf") {
                    files.push(p);
                }
            }
        } else if base.is_file() && files.is_empty() {
            files.push(base);
        }
    }
    files.sort_by(|a, b| a.file_name().cmp(&b.file_name()));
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

/// The longest wait for the next bytes of an answer.
const SILENCE: Duration = Duration::from_secs(if cfg!(test) { 1 } else { 15 });

/// Bytes of a package list or a signature; today's lists have at most 2 MB.
pub(crate) const MAX_LIST: u64 = 64 << 20;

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
        Client::through(ureq::Proxy::try_from_env())
    }

    /// Without a proxy: the servers of the tests.
    #[cfg(test)]
    pub(crate) fn direct() -> Client {
        Client::through(None)
    }

    fn through(proxy: Option<ureq::Proxy>) -> Client {
        let tls = ureq::tls::TlsConfig::builder()
            .root_certs(ureq::tls::RootCerts::PlatformVerifier)
            .build();
        let agent = ureq::Agent::config_builder()
            .tls_config(tls)
            .proxy(proxy)
            // A new attempt is quicker than a line that went silent.
            .timeout_connect(Some(Duration::from_secs(8)))
            .timeout_per_read(Some(SILENCE))
            .max_idle_connections(64)
            .max_idle_connections_per_host(32)
            .user_agent(concat!("yoi/", env!("CARGO_PKG_VERSION")))
            .build()
            .new_agent();
        Client { agent }
    }

    /// A small file, and the tag that names this version of it. With the
    /// `tag` of the one we have (empty: the server gives none), `None`: it did
    /// not change.
    pub fn get(&self, uri: &str, tag: Option<&str>) -> io::Result<Option<(Vec<u8>, String)>> {
        retry(uri, || {
            let Some((body, tag, _)) = self.open(uri, 0, tag, 0)? else { return Ok(None) };
            let mut data = Vec::new();
            body.take(MAX_LIST + 1).read_to_end(&mut data).map_err(|e| io::Error::other(format!("{uri}: {e}")))?;
            if data.len() as u64 > MAX_LIST {
                return Err(io::Error::new(io::ErrorKind::FileTooLarge, format!("{uri}: too big")));
            }
            Ok(Some((data, tag)))
        })
    }

    /// What `uri` gives, its tag, and whether that begins at byte `from`, not at
    /// the start; `None`: `tag` is still current.
    #[allow(clippy::type_complexity)]
    fn open(&self, uri: &str, size: u64, tag: Option<&str>, from: u64) -> io::Result<Option<(Box<dyn Read>, String, bool)>> {
        if let Some(path) = uri.strip_prefix("file://") {
            let f = fs::File::open(path).map_err(|e| match e.kind() {
                io::ErrorKind::NotFound => io::Error::new(e.kind(), format!("{uri}{NOT_FOUND}")),
                k => io::Error::new(k, format!("{uri}: {e}")),
            })?;
            return Ok(Some((Box::new(f), String::new(), false)));
        }
        // The whole body has a time limit: a big package on a slow line
        // (20 kB/s) must still fit.
        let limit = Duration::from_secs(600 + size / 20_000);
        let ask = |url: &str, redirects: u32| {
            let mut req = self
                .agent
                .get(url)
                .config()
                .timeout_recv_body(Some(limit))
                .max_redirects(redirects)
                .max_redirects_will_error(redirects > 0)
                .build();
            if let Some(t) = tag.filter(|t| t.starts_with(['"', 'W'])) {
                req = req.header("If-None-Match", t);
            }
            if from > 0 {
                req = req.header("Range", format!("bytes={from}-"));
            }
            req.call().map_err(|e| match e {
                ureq::Error::StatusCode(404) => io::Error::new(io::ErrorKind::NotFound, format!("{uri}{NOT_FOUND}")),
                e if no_line(&e) => {
                    let host = uri.split('/').nth(2).unwrap_or(uri);
                    io::Error::new(io::ErrorKind::NotConnected, format!("no connection to {host} ({e})"))
                }
                e => io::Error::other(format!("{uri}: {e}{}", clock(&e.to_string()))),
            })
        };
        let header = |r: &ureq::http::Response<ureq::Body>, name| {
            r.headers().get(name).and_then(|v| v.to_str().ok()).unwrap_or("").to_string()
        };
        let mut resp = ask(uri, 0)?;
        let mut new = String::new();
        if resp.status().is_redirection() && resp.status() != 304 {
            let to = header(&resp, "location");
            if let Some(asset) = github_asset(&to) {
                if tag == Some(asset) {
                    return Ok(None);
                }
                new = asset.to_string();
            }
            // Read to its end, or the connection cannot be used again.
            let _ = io::copy(&mut resp.into_body().into_reader().take(1 << 16), &mut io::sink());
            // An address relative to `uri` is ureq's business.
            resp = ask(if to.starts_with("https://") { &to } else { uri }, 10)?;
        }
        if resp.status() == 304 {
            return Ok(None);
        }
        if new.is_empty() {
            new = header(&resp, "etag");
        }
        let rest = from > 0 && resp.status() == 206;
        Ok(Some((Box::new(resp.into_body().into_reader()), new, rest)))
    }

    /// Copies `uri` (http, https or file) of about `size` bytes to `dest`
    /// through `dest.part`; what a cut download left there is not asked for
    /// again. [`verify`] finds out if the two halves are not of one file.
    fn save(&self, uri: &str, dest: &Path, size: u64) -> io::Result<()> {
        let part = dest.with_extension("part");
        if let Some(parent) = dest.parent() {
            fs::create_dir_all(parent)?;
        }
        let Some((body, _, rest)) = self.open(uri, size, None, cut(dest, size))? else {
            return Err(io::Error::other(format!("{uri}: no answer")));
        };
        let mut out = if rest { fs::OpenOptions::new().append(true).open(&part)? } else { fs::File::create(&part)? };
        io::copy(&mut Named(body, uri), &mut Counted(&mut out)).inspect_err(|e| {
            if e.kind() == io::ErrorKind::StorageFull {
                let _ = fs::remove_file(&part);
            }
        })?;
        drop(out);
        fs::rename(&part, dest)
    }
}

/// How much of `dest`, of `size` bytes, an earlier download left.
fn cut(dest: &Path, size: u64) -> u64 {
    fs::metadata(dest.with_extension("part")).map_or(0, |m| if m.len() < size { m.len() } else { 0 })
}

/// The bytes still to fetch.
pub fn missing(jobs: &[Job]) -> u64 {
    jobs.iter().filter(|j| !j.dest.exists()).map(|j| j.pkg.size.saturating_sub(cut(&j.dest, j.pkg.size))).sum()
}

/// What is written also moves the progress bar.
struct Counted<'a>(&'a mut fs::File);

impl io::Write for Counted<'_> {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        self.0.write(buf).inspect(|&n| crate::bar::add(n as u64))
    }

    fn flush(&mut self) -> io::Result<()> {
        self.0.flush()
    }
}

/// GitHub answers with the address of the file itself, `/…/<id of the upload>`
/// and a passing signature: the same address is the same file, so the second
/// request, to another host, is not needed.
fn github_asset(location: &str) -> Option<&str> {
    let (host, _) = location.strip_prefix("https://")?.split_once('/')?;
    let path = location["https://".len() + host.len()..].split('?').next()?;
    (host.ends_with(".githubusercontent.com") && path.starts_with("/github-production-release-asset")).then_some(path)
}

/// Read errors name the address, and are the line's: not the disk's.
struct Named<'a>(Box<dyn Read>, &'a str);

impl Read for Named<'_> {
    fn read(&mut self, buf: &mut [u8]) -> io::Result<usize> {
        self.0.read(buf).map_err(|e| io::Error::other(format!("{}: {e}", self.1)))
    }
}

/// What can be behind a certificate that is not valid now.
fn clock(error: &str) -> &'static str {
    let dates = ["not valid yet", "certificate expired"];
    if dates.iter().any(|d| error.contains(d)) { " (is the clock of this computer right?)" } else { "" }
}

/// No network, as far as this machine can tell.
fn no_line(e: &ureq::Error) -> bool {
    use io::ErrorKind::{ConnectionRefused, HostUnreachable, NetworkDown, NetworkUnreachable};
    match e {
        ureq::Error::HostNotFound => true,
        // The resolver's errors have no kind of their own.
        ureq::Error::Io(e) => matches!(e.kind(), ConnectionRefused | HostUnreachable | NetworkDown | NetworkUnreachable)
            || e.to_string().contains("lookup address"),
        _ => false,
    }
}

/// A cut line or a busy server: twice more; no network: once more, soon. The
/// rest will not change.
fn retry<T>(uri: &str, get: impl Fn() -> io::Result<T>) -> io::Result<T> {
    let mut r = get();
    for wait in [1, 4] {
        let again = |e: &io::Error| e.kind() == io::ErrorKind::Other || e.kind() == io::ErrorKind::NotConnected && wait == 1;
        if uri.starts_with("file:") || !r.as_ref().is_err_and(again) {
            break;
        }
        std::thread::sleep(Duration::from_secs(wait));
        r = get();
    }
    r
}

const NOT_FOUND: &str = ": not found";
const DAMAGED: &str = ", download damaged";

/// Whether an error of [`fetch_all`] can come from a list that is too old: the
/// file is gone, or there is another one under its name.
pub fn outdated(error: &str) -> bool {
    [NOT_FOUND, DAMAGED].iter().any(|e| error.ends_with(e))
}

/// Checks size and the strongest checksum the index gives.
pub fn verify(path: &Path, p: &Pkg) -> io::Result<()> {
    let meta = fs::metadata(path)?;
    if p.size != 0 && meta.len() != p.size {
        return Err(io::Error::other(format!(
            "{}: size {} instead of {}{DAMAGED}",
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
        return Err(io::Error::other(format!("{}: {name} mismatch{DAMAGED}", p.cpv)));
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
/// the cache with the right checksum are not downloaded again. `then` gets each
/// job (its place in `list`) whose file is there, in the thread that fetched it.
pub fn fetch_all(client: &Client, list: &[Job], jobs: usize, quiet: bool, then: &(dyn Fn(usize, &Job) + Sync)) -> Vec<String> {
    // The biggest first: at the end nobody waits for one that started late.
    let mut order: Vec<usize> = (0..list.len()).collect();
    order.sort_by_key(|&i| std::cmp::Reverse(list[i].pkg.size));
    let next = Mutex::new(0usize);
    let done = AtomicUsize::new(0);
    let errors = Mutex::new(Vec::new());
    let failed = AtomicUsize::new(0);
    crate::bar::bytes(if quiet { 0 } else { list.iter().map(|j| j.pkg.size).sum() });
    std::thread::scope(|s| {
        for _ in 0..jobs.max(1).min(list.len().max(1)) {
            s.spawn(|| loop {
                let i = {
                    let mut n = next.lock().unwrap();
                    *n += 1;
                    *n - 1
                };
                let Some(&i) = order.get(i) else { break };
                let job = &list[i];
                if job.dest.exists() && verify(&job.dest, job.pkg).is_ok() {
                    done.fetch_add(1, Ordering::Relaxed);
                    crate::bar::add(job.pkg.size);
                    then(i, job);
                    continue;
                }
                crate::bar::add(cut(&job.dest, job.pkg.size));
                let r = retry(&job.url, || {
                    client.save(&job.url, &job.dest, job.pkg.size).and_then(|_| verify(&job.dest, job.pkg))
                });
                let n = done.fetch_add(1, Ordering::Relaxed) + 1;
                match r {
                    Ok(()) => {
                        failed.store(0, Ordering::Relaxed);
                        if !quiet && !crate::bar::shown() {
                            crate::say!("  ({n}/{}) downloaded {}", list.len(), job.pkg.cpv);
                        }
                        then(i, job);
                    }
                    Err(e) => {
                        let _ = fs::remove_file(&job.dest);
                        let full = e.kind() == io::ErrorKind::StorageFull;
                        let line = e.kind() == io::ErrorKind::Other && !outdated(&e.to_string());
                        if full || e.kind() == io::ErrorKind::NotConnected || line && failed.fetch_add(1, Ordering::Relaxed) >= 2 {
                            *next.lock().unwrap() = list.len(); // the others would fail too
                        }
                        let why = if full { "the disk is full (`yoi clean` frees the downloads)".into() } else { e.to_string() };
                        let mut errors = errors.lock().unwrap();
                        if !errors.contains(&why) {
                            errors.push(why);
                        }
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
    fn a_wrong_clock_is_named() {
        assert!(clock("io: invalid peer certificate: certificate not valid yet: verification time 1").contains("clock"));
        assert_eq!(clock("invalid peer certificate: UnknownIssuer"), "");
    }

    #[test]
    fn a_new_version_that_waits_is_not_read() {
        let root = std::env::temp_dir().join(format!("yoi-binrepos-{}", std::process::id()));
        let dir = root.join("etc/portage/binrepos.conf");
        fs::create_dir_all(&dir).unwrap();
        for (file, name) in [("a.conf", "mine"), ("._cfg0000_a.conf", "new")] {
            fs::write(dir.join(file), format!("[{name}]\nsync-uri = file:///{name}\n")).unwrap();
        }
        let names: Vec<_> = binrepos(&root).unwrap().into_iter().map(|r| r.name).collect();
        fs::remove_dir_all(&root).unwrap();
        assert_eq!(names, ["mine"]);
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
    fn a_cut_download_goes_on_where_it_stopped() {
        use std::io::{BufRead, BufReader, Write};
        let server = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://{}/a", server.local_addr().unwrap());
        // The line is cut; the rest; all, from a server without ranges; the
        // rest of another file, then all of it.
        let answers = [
            ("200 OK\r\nContent-Length: 7", "pay", ""),
            ("206 Partial Content\r\nContent-Length: 4", "load", "bytes=3-"),
            ("200 OK\r\nContent-Length: 7", "payload", "bytes=3-"),
            ("206 Partial Content\r\nContent-Length: 4", "load", "bytes=3-"),
            ("200 OK\r\nContent-Length: 7", "payload", ""),
        ];
        let served = std::thread::spawn(move || {
            for (head, body, range) in answers {
                let (mut c, _) = server.accept().unwrap();
                let asked = BufReader::new(&c)
                    .lines()
                    .map_while(|l| l.ok().filter(|l| !l.is_empty()))
                    .find_map(|l| l.to_lowercase().strip_prefix("range: ").map(str::to_string));
                assert_eq!(asked.unwrap_or_default(), range);
                write!(c, "HTTP/1.1 {head}\r\nConnection: close\r\n\r\n{body}").unwrap();
            }
        });
        let dir = std::env::temp_dir().join(format!("yoi-cut-{}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        let (dest, part) = (dir.join("a.tar"), dir.join("a.part"));
        fs::write(&dest, "payload").unwrap();
        let mut p = Pkg::default();
        p.set("SIZE", "7");
        p.set("SHA1", &hash_file::<sha1::Sha1>(&dest).unwrap());
        for left in [None, Some("pay"), Some("old")] {
            fs::remove_file(&dest).unwrap();
            left.iter().for_each(|l| fs::write(&part, l).unwrap());
            let jobs = [Job { pkg: &p, url: url.clone(), dest: dest.clone() }];
            assert!(fetch_all(&Client::direct(), &jobs, 1, true, &|_, _| ()).is_empty());
            assert_eq!(fs::read(&dest).unwrap(), b"payload");
            assert!(!part.exists());
        }
        served.join().unwrap();
        fs::remove_dir_all(dir).unwrap();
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
        let client = Client::direct();
        let uri = format!("{base}/Packages");
        let (data, tag) = client.get(&uri, None).unwrap().unwrap();
        assert_eq!((&data[..], &tag[..]), (&b"list"[..], "\"one\""));
        assert!(client.get(&uri, Some(&tag)).unwrap().is_none());
        let (_, two) = client.get(&uri, Some(&tag)).unwrap().unwrap();
        assert_eq!(client.get(&uri, Some(&two)).unwrap_err().kind(), io::ErrorKind::NotFound);
        let one = Some("\"one\"".to_string());
        assert_eq!(asked.join().unwrap(), [None, one.clone(), one, Some("\"two\"".into())]);
    }

    #[test]
    fn the_address_of_a_github_file_is_its_tag() {
        use std::io::{BufRead, BufReader, Write};
        let to = "https://objects.githubusercontent.com/github-production-release-asset-2e65be/15/7081-uuid?X-Amz-Date=1";
        let tag = "/github-production-release-asset-2e65be/15/7081-uuid";
        assert_eq!(github_asset(to), Some(tag));
        for other in ["https://example.org/github-production-release-asset/1/2", "/github-production-release-asset/1/2",
            "https://objects.githubusercontent.com/other", "http://objects.githubusercontent.com/github-production-release-asset/1"] {
            assert_eq!(github_asset(other), None);
        }
        let server = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let uri = format!("http://{}/Packages", server.local_addr().unwrap());
        let asked = std::thread::spawn(move || {
            let (mut c, _) = server.accept().unwrap();
            let lines = BufReader::new(&c).lines().map_while(|l| l.ok().filter(|l| !l.is_empty())).collect::<Vec<_>>();
            write!(c, "HTTP/1.1 302 Found\r\nLocation: {to}\r\nContent-Length: 0\r\n\r\n").unwrap();
            lines
        });
        assert!(Client::direct().get(&uri, Some(tag)).unwrap().is_none());
        assert!(!asked.join().unwrap().iter().any(|l| l.to_lowercase().starts_with("if-none-match")));
    }

    #[test]
    fn a_silent_or_cut_line_is_tried_again() {
        use std::io::{BufRead, BufReader, Write};
        let server = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let uri = format!("http://{}/a", server.local_addr().unwrap());
        let served = std::thread::spawn(move || {
            let mut open = Vec::new();
            for sent in ["pay", "payl", "payload"] {
                let (mut c, _) = server.accept().unwrap();
                BufReader::new(&c).lines().map_while(|l| l.ok().filter(|l| !l.is_empty())).for_each(drop);
                write!(c, "HTTP/1.1 200 OK\r\nContent-Length: 7\r\n\r\n{sent}").unwrap();
                if sent == "pay" {
                    open.push(c); // silent; the second one is closed too early
                }
            }
        });
        assert_eq!(Client::direct().get(&uri, None).unwrap().unwrap().0, b"payload");
        served.join().unwrap();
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
        assert!(fetch_all(&Client::new(), &jobs, 4, true, &|_, _| ()).is_empty());
        assert_eq!(fs::read(dir.join("cache/a")).unwrap(), b"payload");
        // What stops one download stops them all, and is said once.
        let offline = |n| Job { pkg: &p, url: "http://127.0.0.1:1/x".into(), dest: dir.join(format!("cache/{n}")) };
        let errs = fetch_all(&Client::direct(), &[offline(1), offline(2), offline(3)], 2, true, &|_, _| ());
        assert!(errs.len() == 1 && errs[0].starts_with("no connection to 127.0.0.1:1 ("), "{errs:?}");
        let full = |n| Job { pkg: &p, url: format!("file://{}", src.display()), dest: dir.join(format!("cache/{n}")) };
        for n in 1..4 {
            std::os::unix::fs::symlink("/dev/full", dir.join(format!("cache/{n}.part"))).unwrap();
        }
        let errs = fetch_all(&Client::new(), &[full(1), full(2), full(3)], 2, true, &|_, _| ());
        assert!(errs.len() == 1 && errs[0].starts_with("the disk is full"), "{errs:?}");
        p.set("SHA1", "00");
        let jobs = [Job { pkg: &p, url: format!("file://{}", src.display()), dest: dir.join("cache/b") }];
        let errs = fetch_all(&Client::new(), &jobs, 4, true, &|_, _| ());
        assert!(errs[0].contains("SHA1 mismatch"), "{errs:?}");
        assert!(!dir.join("cache/b").exists());
        p.set("SIZE", "8");
        assert!(verify(&src, &p).unwrap_err().to_string().contains("size 7 instead of 8"));
        fs::remove_dir_all(dir).unwrap();
    }
}
