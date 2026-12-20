// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Signature checks of gpkg binary packages, without an external gpg
//! (architecture C50). The gpkg `Manifest` is clear-signed by the
//! maintainer's key and gives the size and SHA512 of every other member;
//! checking the Manifest signature, then every member against it, covers
//! the whole package (the per-member `.sig` files add nothing to that).

use openpgp::cert::prelude::*;
use openpgp::parse::stream::{
    MessageLayer, MessageStructure, VerificationHelper, VerifierBuilder,
};
use openpgp::parse::Parse;
use openpgp::policy::StandardPolicy;
use openpgp::KeyHandle;
use sequoia_openpgp as openpgp;
use sha2::Digest;
use std::collections::{HashMap, HashSet};
use std::fs;
use std::io::Read;
use std::path::Path;

/// The keys packages must be signed with.
pub struct Keyring {
    certs: Vec<Cert>,
}

impl Keyring {
    pub fn from_bytes(data: &[u8]) -> Result<Keyring, String> {
        let certs: Vec<Cert> = CertParser::from_bytes(data)
            .map_err(|e| format!("keyring: {e}"))?
            .collect::<openpgp::Result<_>>()
            .map_err(|e| format!("keyring: {e}"))?;
        if certs.is_empty() {
            return Err("keyring: no key in it".into());
        }
        Ok(Keyring { certs })
    }

    pub fn load(path: &Path) -> Result<Keyring, String> {
        let data = fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
        Keyring::from_bytes(&data).map_err(|e| format!("{}: {e}", path.display()))
    }

    /// Checks a clear-signed text; returns the text that was signed.
    pub fn verify_cleartext(&self, signed: &[u8]) -> Result<Vec<u8>, String> {
        let policy = StandardPolicy::new();
        let helper = Helper { certs: self.certs.clone() };
        let mut v = VerifierBuilder::from_bytes(signed)
            .and_then(|b| b.with_policy(&policy, None, helper))
            .map_err(|e| format!("bad signature: {e}"))?;
        let mut text = Vec::new();
        v.read_to_end(&mut text).map_err(|e| format!("bad signature: {e}"))?;
        Ok(text)
    }
}

struct Helper {
    certs: Vec<Cert>,
}

impl VerificationHelper for Helper {
    fn get_certs(&mut self, _ids: &[KeyHandle]) -> openpgp::Result<Vec<Cert>> {
        Ok(self.certs.clone())
    }

    fn check(&mut self, structure: MessageStructure) -> openpgp::Result<()> {
        for layer in structure.into_iter() {
            if let MessageLayer::SignatureGroup { results } = layer {
                if results.iter().any(Result::is_ok) {
                    return Ok(());
                }
                return Err(openpgp::Error::InvalidOperation(
                    "not signed by a key of the keyring".into(),
                )
                .into());
            }
        }
        Err(openpgp::Error::InvalidOperation("no signature".into()).into())
    }
}

/// Checks a gpkg file: container layout, the Manifest signature, then the
/// size and SHA512 of every member against the signed Manifest.
pub fn verify_gpkg(path: &Path, keys: &Keyring) -> Result<(), String> {
    let where_ = path.display();
    let file = fs::File::open(path).map_err(|e| format!("{where_}: {e}"))?;
    let mut outer = tar::Archive::new(file);
    let mut members: Vec<(String, u64, String)> = Vec::new();
    let mut manifest = None;
    let mut prefix: Option<String> = None;
    let entries = outer.entries().map_err(|e| format!("{where_}: {e}"))?;
    for entry in entries {
        let mut entry = entry.map_err(|e| format!("{where_}: {e}"))?;
        let name = entry.path().map_err(|e| format!("{where_}: {e}"))?.to_string_lossy().into_owned();
        let (dir, base) = name
            .split_once('/')
            .filter(|(d, b)| !d.is_empty() && !b.is_empty() && !b.contains('/'))
            .ok_or_else(|| format!("{where_}: unexpected member {name}"))?;
        match &prefix {
            None => prefix = Some(dir.to_string()),
            Some(p) if p != dir => return Err(format!("{where_}: members in two directories")),
            _ => {}
        }
        if members.iter().any(|(n, _, _)| n == base) || (base == "Manifest" && manifest.is_some()) {
            return Err(format!("{where_}: {base} appears twice"));
        }
        let size = entry.header().size().map_err(|e| e.to_string())?;
        if base == "Manifest" {
            let mut data = Vec::new();
            entry.read_to_end(&mut data).map_err(|e| e.to_string())?;
            manifest = Some(data);
            continue;
        }
        let mut h = sha2::Sha512::new();
        let mut buf = vec![0u8; 1 << 17];
        loop {
            let n = entry.read(&mut buf).map_err(|e| format!("{where_}: {e}"))?;
            if n == 0 {
                break;
            }
            h.update(&buf[..n]);
        }
        members.push((base.to_string(), size, crate::merge::hex(&h.finalize())));
    }
    let manifest = manifest.ok_or_else(|| format!("{where_}: no Manifest"))?;
    if !members.iter().any(|(n, _, _)| n == "gpkg-1") {
        return Err(format!("{where_}: not a gpkg (no gpkg-1)"));
    }
    let text = keys.verify_cleartext(&manifest).map_err(|e| format!("{where_}: Manifest: {e}"))?;
    let text = String::from_utf8(text).map_err(|_| format!("{where_}: Manifest is not text"))?;
    let mut records: HashMap<String, (u64, String)> = HashMap::new();
    for line in text.lines() {
        let f: Vec<&str> = line.split_whitespace().collect();
        if f.first() != Some(&"DATA") || f.len() < 3 {
            continue;
        }
        let size = f[2].parse().map_err(|_| format!("{where_}: bad Manifest line {line}"))?;
        let sha = f[3..].chunks(2).find(|c| c[0] == "SHA512" && c.len() == 2).map(|c| c[1]);
        let sha = sha.ok_or_else(|| format!("{where_}: no SHA512 for {} in the Manifest", f[1]))?;
        records.insert(f[1].to_string(), (size, sha.to_lowercase()));
    }
    let mut seen = HashSet::new();
    for (name, size, sha) in &members {
        let (want_size, want_sha) = records
            .get(name)
            .ok_or_else(|| format!("{where_}: {name} is not in the signed Manifest"))?;
        if want_size != size || want_sha != sha {
            return Err(format!("{where_}: {name} does not match the signed Manifest"));
        }
        seen.insert(name.as_str());
    }
    if let Some(missing) = records.keys().find(|k| !seen.contains(k.as_str())) {
        return Err(format!("{where_}: {missing} is missing from the package"));
    }
    Ok(())
}

/// Test helpers: a throwaway key and clear-signing, for the tests only.
#[doc(hidden)]
pub mod testkey {
    use super::*;
    use openpgp::serialize::stream::{Message, Signer};
    use openpgp::serialize::SerializeInto;
    use std::io::Write;

    pub fn generate(uid: &str) -> Cert {
        CertBuilder::general_purpose(Some(uid)).generate().expect("key generation").0
    }

    pub fn armored_public(cert: &Cert) -> Vec<u8> {
        cert.armored().to_vec().expect("armor")
    }

    pub fn clearsign(cert: &Cert, text: &[u8]) -> Vec<u8> {
        let p = StandardPolicy::new();
        let key = cert
            .keys()
            .unencrypted_secret()
            .with_policy(&p, None)
            .supported()
            .alive()
            .revoked(false)
            .for_signing()
            .next()
            .expect("signing key")
            .key()
            .clone()
            .into_keypair()
            .expect("keypair");
        let mut out = Vec::new();
        let message = Message::new(&mut out);
        let mut signer = Signer::new(message, key).expect("signer").cleartext().build().expect("build");
        signer.write_all(text).expect("write");
        signer.finalize().expect("finalize");
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn gpkg_with_manifest(dir: &Path, name: &str, manifest: &dyn Fn(&str) -> Vec<u8>, tamper: bool) -> std::path::PathBuf {
        let members: Vec<(&str, Vec<u8>)> = vec![
            ("gpkg-1", Vec::new()),
            ("metadata.tar.zst", b"meta".to_vec()),
            ("image.tar.zst", b"image data".to_vec()),
        ];
        let mut lines = String::new();
        for (n, d) in &members {
            lines += &format!(
                "DATA {n} {} SHA512 {} BLAKE2B 00\n",
                d.len(),
                crate::merge::hex(&sha2::Sha512::digest(d))
            );
        }
        let path = dir.join(name);
        let mut t = tar::Builder::new(fs::File::create(&path).unwrap());
        let mut add = |n: &str, d: &[u8]| {
            let mut h = tar::Header::new_gnu();
            h.set_size(d.len() as u64);
            h.set_mode(0o644);
            h.set_uid(0);
            h.set_gid(0);
            t.append_data(&mut h, format!("pkg-1/{n}"), d).unwrap();
        };
        for (n, d) in &members {
            let d = if tamper && *n == "image.tar.zst" { b"evil data!".to_vec() } else { d.clone() };
            add(n, &d);
        }
        add("Manifest", &manifest(&lines));
        t.finish().unwrap();
        path
    }

    #[test]
    fn signed_packages_pass_and_tampering_fails() {
        let dir = std::env::temp_dir().join(format!("yoi2-verify-{}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        let good = testkey::generate("yoiCore test <test@yoicore.invalid>");
        let other = testkey::generate("Someone else <x@yoicore.invalid>");
        let keys = Keyring::from_bytes(&testkey::armored_public(&good)).unwrap();

        let ok = gpkg_with_manifest(&dir, "ok.tar", &|m| testkey::clearsign(&good, m.as_bytes()), false);
        verify_gpkg(&ok, &keys).unwrap();

        let bad_key = gpkg_with_manifest(&dir, "k.tar", &|m| testkey::clearsign(&other, m.as_bytes()), false);
        let e = verify_gpkg(&bad_key, &keys).unwrap_err();
        assert!(e.contains("Manifest"), "{e}");

        let unsigned = gpkg_with_manifest(&dir, "u.tar", &|m| m.as_bytes().to_vec(), false);
        assert!(verify_gpkg(&unsigned, &keys).is_err());

        let tampered = gpkg_with_manifest(&dir, "t.tar", &|m| testkey::clearsign(&good, m.as_bytes()), true);
        let e = verify_gpkg(&tampered, &keys).unwrap_err();
        assert!(e.contains("image.tar.zst does not match"), "{e}");

        // The signed text itself cannot be edited.
        let edited = gpkg_with_manifest(&dir, "e.tar", &|m| {
            let s = String::from_utf8(testkey::clearsign(&good, m.as_bytes())).unwrap();
            s.replacen("DATA image.tar.zst 10", "DATA image.tar.zst 11", 1).into_bytes()
        }, false);
        assert!(verify_gpkg(&edited, &keys).is_err());

        assert!(Keyring::from_bytes(b"").is_err());
        fs::remove_dir_all(dir).unwrap();
    }
}
