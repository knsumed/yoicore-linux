// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Package versions and their order, as the Package Manager Specification
//! defines them (PMS 3.2 and 3.3): `1.2.3b_rc4_p1-r2`.

use std::cmp::Ordering;
use std::fmt;

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum Suffix {
    Alpha,
    Beta,
    Pre,
    Rc,
    P,
}

#[derive(Clone, Debug)]
pub struct Version {
    text: String,
    numbers: Vec<String>,
    letter: Option<u8>,
    suffixes: Vec<(Suffix, String)>,
    revision: String,
}

impl Version {
    /// Parses a version; `None` if the text is not a PMS version.
    pub fn parse(text: &str) -> Option<Version> {
        let (main, revision) = match text.rfind("-r") {
            Some(i) if is_digits(&text[i + 2..]) => (&text[..i], text[i + 2..].to_string()),
            _ => (text, String::from("0")),
        };
        let mut parts = main.split('_');
        let head = parts.next()?;
        let (head, letter) = match head.as_bytes().last() {
            Some(c) if c.is_ascii_lowercase() => (&head[..head.len() - 1], Some(*c)),
            _ => (head, None),
        };
        let numbers: Vec<String> = head.split('.').map(str::to_string).collect();
        if numbers.iter().any(|n| !is_digits(n)) {
            return None;
        }
        let mut suffixes = Vec::new();
        for part in parts {
            let (kind, rest) = [
                ("alpha", Suffix::Alpha),
                ("beta", Suffix::Beta),
                ("pre", Suffix::Pre),
                ("rc", Suffix::Rc),
                ("p", Suffix::P),
            ]
            .iter()
            .find_map(|(name, kind)| part.strip_prefix(name).map(|r| (*kind, r)))?;
            if !rest.is_empty() && !is_digits(rest) {
                return None;
            }
            suffixes.push((kind, rest.to_string()));
        }
        Some(Version { text: text.to_string(), numbers, letter, suffixes, revision })
    }

    pub fn as_str(&self) -> &str {
        &self.text
    }

    /// The version without its `-rN` part.
    pub fn without_revision(&self) -> &str {
        match self.text.rfind("-r") {
            Some(i) if is_digits(&self.text[i + 2..]) => &self.text[..i],
            _ => &self.text,
        }
    }

    /// PMS `~` operator: same version, any revision.
    pub fn same_ignoring_revision(&self, other: &Version) -> bool {
        let mut a = self.clone();
        let mut b = other.clone();
        a.revision = "0".into();
        b.revision = "0".into();
        a.cmp(&b) == Ordering::Equal
    }
}

fn is_digits(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|c| c.is_ascii_digit())
}

/// Compares two strings of digits as integers of any size.
fn cmp_int(a: &str, b: &str) -> Ordering {
    let a = a.trim_start_matches('0');
    let b = b.trim_start_matches('0');
    a.len().cmp(&b.len()).then_with(|| a.cmp(b))
}

impl Ord for Version {
    fn cmp(&self, other: &Self) -> Ordering {
        // PMS 3.3, algorithms 3.2 to 3.7.
        let ord = cmp_int(&self.numbers[0], &other.numbers[0]);
        if ord != Ordering::Equal {
            return ord;
        }
        let n = self.numbers.len().min(other.numbers.len());
        for i in 1..n {
            let (a, b) = (&self.numbers[i], &other.numbers[i]);
            let ord = if a.starts_with('0') || b.starts_with('0') {
                a.trim_end_matches('0').cmp(b.trim_end_matches('0'))
            } else {
                cmp_int(a, b)
            };
            if ord != Ordering::Equal {
                return ord;
            }
        }
        let ord = self.numbers.len().cmp(&other.numbers.len());
        if ord != Ordering::Equal {
            return ord;
        }
        let ord = self.letter.cmp(&other.letter);
        if ord != Ordering::Equal {
            return ord;
        }
        let n = self.suffixes.len().min(other.suffixes.len());
        for i in 0..n {
            let (ka, na) = &self.suffixes[i];
            let (kb, nb) = &other.suffixes[i];
            let ord = ka.cmp(kb).then_with(|| cmp_int(na, nb));
            if ord != Ordering::Equal {
                return ord;
            }
        }
        if self.suffixes.len() > n {
            return if self.suffixes[n].0 == Suffix::P { Ordering::Greater } else { Ordering::Less };
        }
        if other.suffixes.len() > n {
            return if other.suffixes[n].0 == Suffix::P { Ordering::Less } else { Ordering::Greater };
        }
        cmp_int(&self.revision, &other.revision)
    }
}

impl PartialOrd for Version {
    fn partial_cmp(&self, other: &Self) -> Option<Ordering> {
        Some(self.cmp(other))
    }
}

impl PartialEq for Version {
    fn eq(&self, other: &Self) -> bool {
        self.cmp(other) == Ordering::Equal
    }
}

impl Eq for Version {}

impl fmt::Display for Version {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.text)
    }
}

/// A category/name-version triple, as in `x11-libs/gtk+-3.24.49-r1`.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Cpv {
    pub category: String,
    pub name: String,
    pub version: Version,
}

impl Cpv {
    pub fn parse(text: &str) -> Option<Cpv> {
        let (category, pf) = text.split_once('/')?;
        let (name, version) = split_pf(pf)?;
        // PMS 3.1: nothing else may reach a path or a terminal.
        let plain = |s: &str| {
            !s.starts_with(['.', '-', '+']) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b"+_.-".contains(&b))
        };
        if category.is_empty() || !plain(category) || !plain(name) {
            return None;
        }
        Some(Cpv { category: category.to_string(), name: name.to_string(), version })
    }

    /// `category/name`.
    pub fn cp(&self) -> String {
        format!("{}/{}", self.category, self.name)
    }

    /// `name-version`, the vdb directory name.
    pub fn pf(&self) -> String {
        format!("{}-{}", self.name, self.version)
    }
}

impl fmt::Display for Cpv {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}/{}-{}", self.category, self.name, self.version)
    }
}

/// Splits `name-version` at the first `-` that starts a valid version.
pub fn split_pf(pf: &str) -> Option<(&str, Version)> {
    let bytes = pf.as_bytes();
    for (i, c) in bytes.iter().enumerate() {
        if *c == b'-' && i > 0 && bytes.get(i + 1).is_some_and(u8::is_ascii_digit)
            && let Some(v) = Version::parse(&pf[i + 1..]) {
                return Some((&pf[..i], v));
            }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    fn v(s: &str) -> Version {
        Version::parse(s).unwrap_or_else(|| panic!("bad version {s}"))
    }

    #[test]
    fn order_follows_pms() {
        let ordered = [
            "0.9", "1", "1.0", "1.0.0", "1.0a", "1.0_alpha", "1.0_beta2", "1.0_pre", "1.0_rc1",
            "1.0-r1", "1.0_p1", "1.01", "1.1", "1.2_alpha1_p2", "1.2", "1.10", "2", "10",
        ];
        let expected = [
            "0.9", "1", "1.0_alpha", "1.0_beta2", "1.0_pre", "1.0_rc1", "1.0", "1.0-r1",
            "1.0_p1", "1.0a", "1.0.0", "1.01", "1.1", "1.2_alpha1_p2", "1.2", "1.10", "2", "10",
        ];
        let mut got: Vec<Version> = ordered.iter().map(|s| v(s)).collect();
        got.sort();
        let got: Vec<&str> = got.iter().map(Version::as_str).collect();
        assert_eq!(got, expected);
    }

    #[test]
    fn leading_zero_components_compare_as_strings() {
        assert!(v("1.01") < v("1.1"));
        assert!(v("1.010") == v("1.01"));
        assert!(v("1.002") < v("1.01"));
        assert!(v("99999999999999999999999") > v("9999999999999999999999"));
    }

    #[test]
    fn invalid_versions_are_rejected() {
        for bad in ["", "a", "1..2", "1.2_foo", "1.2-r", "1_rc_x", "1.2ab"] {
            assert!(Version::parse(bad).is_none(), "{bad}");
        }
    }

    #[test]
    fn cpv_split_handles_dashes_in_names() {
        let c = Cpv::parse("x11-libs/gtk+-3.24.49-r1").unwrap();
        assert_eq!((c.category.as_str(), c.name.as_str()), ("x11-libs", "gtk+"));
        assert_eq!(c.version.as_str(), "3.24.49-r1");
        let c = Cpv::parse("dev-python/python-dateutil-2.9.0_p1").unwrap();
        assert_eq!(c.name, "python-dateutil");
        let c = Cpv::parse("media-fonts/font-misc-1-1.0.4").unwrap();
        assert_eq!(c.name, "font-misc-1");
        assert!(Cpv::parse("dev-libs/foo").is_none());
    }

    #[test]
    fn tilde_ignores_revision() {
        assert!(v("1.2-r3").same_ignoring_revision(&v("1.2")));
        assert!(!v("1.2.1").same_ignoring_revision(&v("1.2")));
        assert_eq!(v("1.2-r3").without_revision(), "1.2");
    }
}
