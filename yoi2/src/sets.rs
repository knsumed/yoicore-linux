//! Package sets (`@yoicore-desktop`), as Portage reads them: the user's in
//! /etc/portage/sets, those of the yoiCore repository, and @system. pacman
//! calls them groups.

use std::collections::HashSet;
use std::fs;
use std::path::Path;

pub const SETS: &str = "usr/share/yoicore/repo/sets";
const USER_SETS: &str = "etc/portage/sets";

/// Replaces every `@name` in `words` with the atoms of its set file (sets
/// inside sets too); other words pass through unchanged.
pub fn expand(root: &Path, words: &[String]) -> Result<Vec<String>, String> {
    let mut out = Vec::new();
    let mut seen = HashSet::new();
    for w in words {
        add(root, w, &mut seen, &mut out)?;
    }
    Ok(out)
}

fn add(root: &Path, word: &str, seen: &mut HashSet<String>, out: &mut Vec<String>) -> Result<(), String> {
    let Some(name) = word.strip_prefix('@') else {
        out.push(word.to_string());
        return Ok(());
    };
    if !seen.insert(name.to_string()) {
        return Ok(());
    }
    if name == "system" {
        let base = crate::world::system(root).map_err(|e| e.to_string())?;
        if base.is_empty() {
            return Err("@system: no list of the base system in the profile".into());
        }
        out.extend(base.iter().map(|a| a.to_string()));
        return Ok(());
    }
    let mine = root.join(USER_SETS).join(name);
    let file = if mine.exists() { mine } else { root.join(SETS).join(name) };
    let text = fs::read_to_string(&file).map_err(|e| format!("@{name}: no such set ({}: {e})", file.display()))?;
    for line in text.lines() {
        let line = line.split('#').next().unwrap_or("").trim();
        if !line.is_empty() {
            add(root, line, seen, out)?;
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn nested_sets_expand_once() {
        let root = std::env::temp_dir().join(format!("yoi-sets-{}", std::process::id()));
        let dir = root.join(SETS);
        fs::create_dir_all(&dir).unwrap();
        fs::write(dir.join("desk"), "# comment\n@base\nwww-client/firefox-bin\n\n@base\n").unwrap();
        fs::write(dir.join("base"), "gui-wm/advina # the desktop\n").unwrap();
        let words = ["@desk".to_string(), "app-misc/x".to_string()];
        assert_eq!(expand(&root, &words).unwrap(), ["gui-wm/advina", "www-client/firefox-bin", "app-misc/x"]);
        // The user's own sets, and @system.
        fs::create_dir_all(root.join(USER_SETS)).unwrap();
        fs::write(root.join(USER_SETS).join("mine"), "app-misc/jq\n@system\n").unwrap();
        fs::create_dir_all(root.join("etc/portage/profile")).unwrap();
        fs::write(root.join("etc/portage/profile/packages"), "*sys-apps/sed\n").unwrap();
        assert_eq!(expand(&root, &["@mine".to_string()]).unwrap(), ["app-misc/jq", "sys-apps/sed"]);
        assert!(expand(&root, &["@nope".to_string()]).unwrap_err().contains("@nope: no such set"));
        fs::remove_dir_all(&root).unwrap();
    }
}
