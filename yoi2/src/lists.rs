// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Fetching the package list of one release and deciding whether to believe
//! it (architecture C75): `Packages.asc` is its signature, `TIMESTAMP` its
//! age, `YOI_RELEASE` the release it is for.

use crate::fetch::{Client, MAX_LIST};
use crate::index::Index;
use crate::merge::hex;
use crate::verify::{Keyring, FUTURE};
use sha2::Digest;
use std::collections::HashMap;
use std::fs;
use std::io::{self, Read};
use std::path::Path;
use std::time::Duration;

/// `TIMESTAMP` of the last signed list accepted from each release, by URI.
pub type Accepted = HashMap<String, u64>;

pub fn read_accepted(text: &str) -> Accepted {
    let line = |l: &str| l.split_once(' ').and_then(|(t, uri)| Some((uri.to_string(), t.parse().ok()?)));
    text.lines().filter_map(line).collect()
}

pub fn write_accepted(a: &Accepted) -> String {
    a.iter().map(|(uri, t)| format!("{t} {uri}\n")).collect()
}

/// `Packages.sums` of the first release: the SHA256 of the lists the releases
/// have now. Only a hint, not signed: whoever serves a wrong one could as well
/// serve old lists.
pub struct Sums<'a> {
    parent: &'a str,
    text: String,
}

impl Sums<'_> {
    /// `file` keeps the last one, below its tag. An error: there is no network.
    pub fn fetch<'a>(client: &Client, first: &'a str, file: &Path) -> io::Result<Sums<'a>> {
        let known = fs::read_to_string(file).unwrap_or_default();
        let (tag, text) = known.split_once('\n').unwrap_or_default();
        let text = match client.get(&format!("{first}/Packages.sums"), Some(tag)) {
            Ok(None) => text.to_string(),
            Ok(Some((data, tag))) => {
                let text = String::from_utf8_lossy(&data).into_owned();
                let _ = fs::write(file, format!("{tag}\n{text}")); // without it, asked again
                text
            }
            Err(e) if e.kind() == io::ErrorKind::NotConnected => return Err(e),
            Err(_) => String::new(), // no hint: every release is asked
        };
        Ok(Sums { parent: first.rsplit_once('/').map_or("", |(p, _)| p), text })
    }

    /// SHA256 and name of the release at `uri`.
    fn find(&self, uri: &str) -> Option<(&str, &str)> {
        let name = uri.strip_prefix(self.parent)?.strip_prefix('/')?;
        self.text.lines().filter_map(|l| l.split_once("  ")).find(|(_, n)| *n == name)
    }

    /// Whether it names every release there is: not while they are replaced.
    pub fn complete(&self) -> bool {
        self.text.contains("  ")
    }

    pub fn knows(&self, uri: &str) -> bool {
        self.find(uri).is_some()
    }

    /// Whether the release at `uri` still has the list in `file`; `None`: ask it.
    pub fn same(&self, uri: &str, file: &Path) -> Option<bool> {
        let (sum, _) = self.find(uri)?;
        Some(hex(&sha2::Sha256::digest(fs::read(file).ok()?)) == sum)
    }
}

/// `Packages.tar.zst` of the first release (C85): every list and signature in
/// one download. It may be older than they are: a list counts only if it is
/// the one that `Packages.sums` names, and is then checked like any other.
#[derive(Default)]
pub struct Bundle(HashMap<String, Vec<u8>>);

impl Bundle {
    /// Empty when there is none: the releases are asked.
    pub fn fetch(client: &Client, first: &str) -> Bundle {
        let read = || {
            let (data, _) = client.get(&format!("{first}/Packages.tar.zst"), None)?.unwrap_or_default();
            let mut files = HashMap::new();
            for e in tar::Archive::new(zstd::Decoder::new(&data[..])?.take(4 * MAX_LIST)).entries()? {
                let (mut e, mut file) = (e?, Vec::new());
                e.read_to_end(&mut file)?;
                files.insert(e.path()?.to_string_lossy().into_owned(), file);
            }
            Ok::<_, io::Error>(files)
        };
        Bundle(read().unwrap_or_default())
    }

    /// The list of the release at `uri`; `None`: ask it.
    pub fn list(&self, uri: &str, sums: &Sums, check: Option<&Check>) -> Option<List> {
        let (sum, name) = sums.find(uri)?;
        let data = self.0.get(&format!("{name}/Packages")).filter(|d| hex(&sha2::Sha256::digest(d)) == sum)?;
        let sig = |file: &str| self.0.get(&format!("{name}/{file}")).cloned().ok_or(io::ErrorKind::NotFound.into());
        believe(uri, data.clone(), String::new(), check, sig).ok()
    }
}

pub struct Check<'a> {
    /// The error says why there is no key; it counts once a signature needs it.
    pub keys: &'a Result<Keyring, String>,
    pub accepted: &'a Accepted,
}

pub enum List {
    /// What we have is current.
    Same,
    /// No such release (yet).
    Missing,
    /// `signed`: the TIMESTAMP under the signature.
    New { text: String, index: Box<Index>, tag: String, signed: Option<u64> },
}

fn refuse(why: String) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, why)
}

/// The list of the release at `uri`; `tag`: which one we have. `check`: `None`
/// believes everything. A publisher replaces the list and its signature one
/// after the other, and GitHub shows it with a delay (over 35 s seen): what does not fit is asked
/// for again before it is refused. So is a missing list, unless `sure` that
/// there is none: without it, its packages would silently not exist.
pub fn fetch(client: &Client, uri: &str, tag: Option<&str>, check: Option<&Check>, sure: bool) -> io::Result<List> {
    let waits: &[u64] = if uri.starts_with("file:") { &[] } else { &[2, 5, 10, 20, 40, 60] };
    let mut r = attempt(client, uri, tag, check);
    for wait in waits {
        let again = match &r {
            Ok(List::Missing) => !sure,
            Ok(_) => false,
            Err(e) => e.kind() == io::ErrorKind::InvalidData,
        };
        if !again {
            break;
        }
        std::thread::sleep(Duration::from_secs(*wait));
        r = attempt(client, uri, tag, check);
    }
    r
}

fn attempt(client: &Client, uri: &str, tag: Option<&str>, check: Option<&Check>) -> io::Result<List> {
    // `.new`: the publisher is about to give it its name.
    let list = || match client.get(&format!("{uri}/Packages"), tag) {
        Err(e) if e.kind() == io::ErrorKind::NotFound => client.get(&format!("{uri}/Packages.new"), None),
        r => r,
    };
    // Both at once when the list is sure to be new.
    let (list, mut sig) = std::thread::scope(|s| {
        let sig = (check.is_some() && tag.is_none()).then(|| s.spawn(|| client.get(&format!("{uri}/Packages.asc"), None)));
        (list(), sig.and_then(|h| h.join().ok()))
    });
    let (data, tag) = match list {
        Ok(Some(new)) => new,
        Ok(None) => return Ok(List::Same),
        Err(e) if e.kind() == io::ErrorKind::NotFound && check.is_some_and(|c| c.accepted.contains_key(uri)) => {
            return Err(refuse("there is none any more, but there was a signed one".into()));
        }
        Err(e) if e.kind() == io::ErrorKind::NotFound => return Ok(List::Missing),
        Err(e) => return Err(e),
    };
    believe(uri, data, tag, check, |name| {
        let sig = sig.take().unwrap_or_else(|| client.get(&format!("{uri}/{name}"), None))?;
        Ok(sig.unwrap_or_default().0)
    })
}

/// The list in `data`, if it is right; `sig` gives a signature by its name.
fn believe(
    uri: &str, data: Vec<u8>, tag: String, check: Option<&Check>, mut sig: impl FnMut(&str) -> io::Result<Vec<u8>>,
) -> io::Result<List> {
    let before = check.and_then(|c| c.accepted.get(uri).copied());
    let mut good = false;
    if let Some(c) = check {
        let mut bad = None;
        for name in ["Packages.asc", "Packages.asc.new"] {
            let sig = match sig(name) {
                Ok(sig) => sig,
                Err(e) if e.kind() == io::ErrorKind::NotFound => continue,
                Err(e) => return Err(e),
            };
            match c.keys.as_ref().map_err(|e| io::Error::other(e.clone()))?.verify_detached(&data, &sig) {
                Ok(()) => good = true,
                Err(e) => bad = bad.or(Some(e)),
            }
            if good {
                break;
            }
        }
        match bad {
            _ if good => {}
            // To ask again would not help.
            Some(e) if e.ends_with(FUTURE) => return Err(io::Error::other(format!("it {e}"))),
            Some(e) => return Err(refuse(format!("it {e}"))),
            None if before.is_some() => return Err(refuse("it is not signed, but an earlier one was".into())),
            None => return Err(refuse("it is not signed".into())),
        }
    }
    let text = String::from_utf8(data).map_err(|_| refuse("it is not text".into()))?;
    let index = Box::new(Index::parse_packages(&text).map_err(refuse)?);
    let mut signed = None;
    if good {
        let release = index.header("YOI_RELEASE").unwrap_or("no release");
        if uri.rsplit('/').next() != Some(release) {
            return Err(refuse(format!("it is the list of {}", release.escape_debug())));
        }
        let time: u64 = index.header("TIMESTAMP").and_then(|t| t.parse().ok()).ok_or_else(|| refuse("it has no date".into()))?;
        if let Some(b) = before.filter(|b| time < *b) {
            return Err(refuse(format!("it is older than the one accepted before (TIMESTAMP {time}, was {b})")));
        }
        signed = Some(time);
    }
    Ok(List::New { text, index, tag, signed })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::verify::testkey;
    use std::io::{BufRead, BufReader, Write};

    /// Serves `answers`, in any order of paths: the end of the path and the body.
    fn server(mut answers: Vec<(&'static str, Option<Vec<u8>>)>) -> (String, std::thread::JoinHandle<()>) {
        let s = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let uri = format!("http://{}/packages-2", s.local_addr().unwrap());
        (uri, std::thread::spawn(move || {
            while !answers.is_empty() {
                let (mut c, _) = s.accept().unwrap();
                let asked: Vec<String> = BufReader::new(&c).lines().map_while(|l| l.ok().filter(|l| !l.is_empty())).collect();
                let i = answers.iter().position(|(path, _)| asked[0].contains(&format!("/packages-2/{path} ")));
                let body = answers.remove(i.unwrap_or_else(|| panic!("{asked:?}"))).1;
                let state = if body.is_some() { "200 OK" } else { "404 Not Found" };
                let body = body.unwrap_or_default();
                write!(c, "HTTP/1.1 {state}\r\nContent-Length: {}\r\nConnection: close\r\n\r\n", body.len()).unwrap();
                c.write_all(&body).unwrap();
            }
        }))
    }

    #[test]
    fn sums_tell_what_changed() {
        let dir = std::env::temp_dir().join(format!("yoi2-sums-{}", std::process::id()));
        fs::create_dir_all(dir.join("packages")).unwrap();
        let (list, kept) = (dir.join("list"), dir.join("kept"));
        fs::write(&list, "text").unwrap();
        let first = format!("file://{}/packages", dir.display());
        let sum = hex(&sha2::Sha256::digest("text"));
        fs::write(dir.join("packages/Packages.sums"), format!("{sum}  packages\n00  packages-2\n")).unwrap();
        let sums = Sums::fetch(&Client::new(), &first, &kept).unwrap();
        assert_eq!(sums.same(&first, &list), Some(true));
        assert_eq!(sums.same(&format!("{first}-2"), &list), Some(false));
        assert_eq!(sums.same(&format!("{first}-3"), &list), None);
        assert_eq!(sums.same("https://example.org/packages", &list), None);
        fs::write(dir.join("packages/Packages.sums"), "being replaced\n").unwrap();
        assert_eq!(Sums::fetch(&Client::new(), &first, &kept).unwrap().same(&first, &list), None);
        fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn a_list_and_its_signature_are_replaced_one_after_the_other() {
        let key = testkey::generate("yoiCore test");
        let keys = Keyring::from_bytes(&testkey::armored_public(&key));
        let list = |time: u32| format!("TIMESTAMP: {time}\nYOI_RELEASE: packages-2\n\nCPV: a/b-{time}\n").into_bytes();
        let (old, new) = (list(1), list(2));
        let (old_sig, new_sig) = (testkey::detached(&key, &old), testkey::detached(&key, &new));
        let (index, index_new, sig, sig_new) = ("Packages", "Packages.new", "Packages.asc", "Packages.asc.new");
        let stages = [
            // The old list has just been deleted; the signature is still the old one.
            vec![(index, None), (index_new, Some(new.clone())), (sig, Some(old_sig.clone())), (sig_new, Some(new_sig.clone()))],
            // The old signature too.
            vec![(index, Some(new.clone())), (sig, None), (sig_new, Some(new_sig.clone()))],
            // Everything was replaced between the two requests: again.
            vec![(index, Some(old.clone())), (sig, Some(new_sig.clone())), (sig_new, None),
                (index, Some(new.clone())), (sig, Some(new_sig.clone()))],
            // Neither name is there yet.
            vec![(index, None), (index_new, None), (sig, None), (index, Some(new.clone())), (sig, Some(new_sig.clone()))],
        ];
        let last = stages.len() - 1;
        for (i, stage) in stages.into_iter().enumerate() {
            let first = i == last;
            let (uri, served) = server(stage);
            // The last one: a new system, which has accepted nothing yet.
            let accepted = if first { Accepted::new() } else { Accepted::from([(uri.clone(), 1)]) };
            let check = Check { keys: &keys, accepted: &accepted };
            let List::New { signed, text, .. } = fetch(&Client::direct(), &uri, None, Some(&check), false).unwrap() else { panic!() };
            assert_eq!((signed, text.as_bytes()), (Some(2), &new[..]));
            served.join().unwrap();
        }
    }

    #[test]
    fn what_is_refused() {
        let key = testkey::generate("yoiCore test");
        let keys = Keyring::from_bytes(&testkey::armored_public(&key));
        let dir = std::env::temp_dir().join(format!("yoi2-lists-{}/packages-2", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let uri = format!("file://{}", dir.display());
        let try_it = |text: Option<&str>, sig: Option<Vec<u8>>, before: Option<u64>| {
            for (name, data) in [("Packages", text.map(|t| t.as_bytes().to_vec())), ("Packages.asc", sig)] {
                let _ = std::fs::remove_file(dir.join(name));
                if let Some(d) = data {
                    std::fs::write(dir.join(name), d).unwrap();
                }
            }
            let accepted: Accepted = read_accepted(&write_accepted(&before.map(|b| (uri.clone(), b)).into_iter().collect()));
            match fetch(&Client::new(), &uri, None, Some(&Check { keys: &keys, accepted: &accepted }), false) {
                Ok(List::New { signed, .. }) => format!("{signed:?}"),
                Ok(_) => "missing".into(),
                Err(e) => e.to_string(),
            }
        };
        let text = "TIMESTAMP: 5\nYOI_RELEASE: packages-2\n\nCPV: a/b-1\n";
        let sig = |t: &str| Some(testkey::detached(&key, t.as_bytes()));
        for before in [None, Some(4), Some(5)] {
            assert_eq!(try_it(Some(text), sig(text), before), "Some(5)");
        }
        assert_eq!(try_it(None, None, None), "missing");
        for (text, sig, before, why) in [
            (Some(text), sig(text), Some(6), "older than the one accepted"),
            (Some(text), None, None, "it is not signed"),
            (Some(text), None, Some(5), "an earlier one was"),
            (None, None, Some(5), "there is none any more"),
            (Some(text), sig("other"), None, "the signed text was altered"),
            (Some(text), Some(testkey::detached(&testkey::generate("x"), text.as_bytes())), None, "a key that is not ours"),
            (Some(text), Some(b"rubbish".to_vec()), None, "bad signature"),
            (Some(text), Some(Vec::new()), None, "bad signature"),
        ] {
            let got = try_it(text, sig, before);
            assert!(got.contains(why), "{got} instead of {why}");
        }
        // Not the kind that is asked for again.
        let tomorrow = std::time::SystemTime::now() + Duration::from_secs(86400);
        let check = Check { keys: &keys, accepted: &Accepted::new() };
        let late = testkey::detached_at(&key, text.as_bytes(), tomorrow);
        let r = believe(&uri, text.into(), String::new(), Some(&check), |_| Ok(late.clone()));
        assert!(r.is_err_and(|e| e.kind() == io::ErrorKind::Other && e.to_string().contains("clock")));
        // The signed list of another release would hide this one's packages.
        for (header, why) in [("TIMESTAMP: 5\nYOI_RELEASE: packages-3", "it is the list of packages-3"),
            ("TIMESTAMP: 5", "the list of no release"), ("YOI_RELEASE: packages-2", "it has no date")] {
            let got = try_it(Some(header), sig(header), None);
            assert!(got.contains(why), "{got} instead of {why}");
        }
        std::fs::remove_dir_all(dir.parent().unwrap()).unwrap();
    }
}
