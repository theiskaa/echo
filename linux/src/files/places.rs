//! Where files sent here are saved: Downloads/Echo, under a name that is free.

use super::store::{hold, open_folder};
use crate::wire::is_allowed_text_char;
use std::fs;
use std::io;
use std::os::fd::OwnedFd;
use std::path::{Path, PathBuf};

// How far the numbers go before giving up, as `FreeName.most`.
const MOST: usize = 9_999;
// The most bytes a name takes on a disk here.
const LONGEST: usize = 255;
const ARRIVING: &str = ".arriving-";

/// Downloads/Echo, made when it isn't there and held open. Downloads may be a link to wherever they keep
/// it; Echo in it may not, so nothing is written through one put there.
pub fn saved_folder(echo: &Path) -> io::Result<OwnedFd> {
    fs::create_dir_all(echo)?;
    open_folder(None, echo)
}

/// Where the person's Downloads/Echo is: none when they have no home.
pub fn echo_folder() -> Option<PathBuf> {
    let folder = |name| std::env::var_os(name).filter(|value| !value.is_empty()).map(PathBuf::from);
    let home = folder("HOME")?;
    let config = folder("XDG_CONFIG_HOME").unwrap_or_else(|| home.join(".config"));
    let named = fs::read_to_string(config.join("user-dirs.dirs")).unwrap_or_default();
    Some(downloads(&home, &named).join("Echo"))
}

// Where Downloads is by the text of `user-dirs.dirs`: `XDG_DOWNLOAD_DIR="$HOME/…"`, or an absolute path. The home
// folder itself there means that there is none.
fn downloads(home: &Path, named: &str) -> PathBuf {
    let value = named.lines().rev().find_map(|line| line.trim().strip_prefix("XDG_DOWNLOAD_DIR="));
    let value = value.and_then(|value| value.trim().strip_prefix('"')?.strip_suffix('"'));
    let place = value.and_then(|value| {
        let (base, rest) = match value.strip_prefix("$HOME") {
            Some(rest) => (home, rest),
            None => (Path::new("/"), value),
        };
        // It is a shell's text: what a backslash stands before is meant as it is.
        let mut rest = rest.strip_prefix('/')?.chars();
        let mut plain = String::new();
        while let Some(next) = rest.next() {
            plain.push(if next == '\\' { rest.next()? } else { next });
        }
        Some(base.join(plain.trim_matches('/')))
    });
    place.filter(|place| place != home && place != Path::new("/")).unwrap_or_else(|| home.join("Downloads"))
}

// A name in two, before its extension: from the last dot, unless that dot starts the name, or so much follows it that a
// cut could leave nothing before it.
fn split(name: &str) -> (&str, &str) {
    let dot = name.rfind('.').filter(|dot| *dot > 0 && name.len() - dot <= LONGEST / 2);
    name.split_at(dot.unwrap_or(name.len()))
}

// The start of a name cut at a letter, so that it fits with what follows.
fn cut(stem: &str, tail: &str) -> String {
    let mut end = stem.len().min(LONGEST - tail.len());
    while !stem.is_char_boundary(end) {
        end -= 1;
    }
    format!("{}{tail}", &stem[..end])
}

/// A name as it may be sent: without what text there can't hold, and cut before its extension.
pub fn fitted(name: &str) -> String {
    let allowed = |part: &str| part.chars().filter(|letter| is_allowed_text_char(*letter)).collect::<String>();
    let (stem, suffix) = split(name);
    cut(&allowed(stem), &allowed(suffix))
}

/// A name, then as Finder names a second copy: `report 2.pdf`, `notes 3`, `.zshrc 2`.
pub fn candidates(name: &str) -> impl Iterator<Item = String> + '_ {
    let (stem, suffix) = split(name);
    (1..=MOST).map(move |number| if number == 1 { name.to_owned() } else { cut(stem, &format!(" {number}{suffix}")) })
}

/// A name for the folder a transfer arrives in: beside where it is saved, so that saving it is a rename on one disk.
pub fn arriving_name() -> String {
    format!("{ARRIVING}{}", random_name())
}

/// A name nothing has.
pub fn random_name() -> String {
    format!("{:016x}", rand::random::<u64>())
}

/// Whether Echo made a name so.
pub fn is_random(name: &str) -> bool {
    name.len() == 16 && name.bytes().all(|byte| byte.is_ascii_hexdigit())
}

/// Removes what a transfer left in a folder files are saved in when this program was stopped under it. One still
/// arriving is held by its lock.
pub fn clear(echo: &Path) {
    let (Ok(folder), Ok(entries)) = (open_folder(None, echo), fs::read_dir(echo)) else { return };
    for name in entries.flatten().map(|entry| entry.file_name()) {
        if !name.to_str().and_then(|name| name.strip_prefix(ARRIVING)).is_some_and(is_random) {
            continue;
        }
        // Held until it is gone, or one just being made could be taken for one that was left.
        if let Ok(left) = open_folder(Some(&folder), Path::new(&name))
            && hold(&left).is_ok()
        {
            let _ = fs::remove_dir_all(echo.join(name));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::store::tests::Saved;
    use super::*;

    #[test]
    fn downloads_is_where_the_persons_folders_say() {
        let place = |line: &str| downloads(Path::new("/home/a"), &format!("# made for a\n{line}\n"));
        for (line, folder) in [
            (r#"XDG_DOWNLOAD_DIR="$HOME/Stuff/In""#, "/home/a/Stuff/In"),
            (r#"XDG_DOWNLOAD_DIR="/data/in""#, "/data/in"),
            (r#"XDG_DOWNLOAD_DIR="$HOME/a\$b\"c""#, r#"/home/a/a$b"c"#),
            (r#"XDG_DOWNLOAD_DIR="$HOME/""#, "/home/a/Downloads"),
            (r#"XDG_DOWNLOAD_DIR="$HOME""#, "/home/a/Downloads"),
            (r#"XDG_DOWNLOAD_DIR="in""#, "/home/a/Downloads"),
            (r#"XDG_MUSIC_DIR="$HOME/Music""#, "/home/a/Downloads"),
        ] {
            assert_eq!(place(line), Path::new(folder), "{line}");
        }
    }

    #[test]
    fn a_name_taken_is_numbered_before_its_extension() {
        let second = |name| candidates(name).nth(1).unwrap();
        for (name, next) in
            [("report.pdf", "report 2.pdf"), ("notes", "notes 2"), (".zshrc", ".zshrc 2"), ("a.tar.gz", "a.tar 2.gz")]
        {
            assert_eq!(second(name), next);
        }
        let long = format!("{}.jpeg", "é".repeat(125));
        assert_eq!(second(&long), format!("{} 2.jpeg", "é".repeat(124)));
        assert_eq!(second(&"n".repeat(255)), format!("{} 2", "n".repeat(253)));
    }

    #[test]
    fn only_what_a_stopped_program_left_is_cleared() {
        let saved = Saved::new();
        let arriving = saved.store();
        for name in [".arriving-0123456789abcdef", ".arriving-notes", "mine"] {
            fs::create_dir(saved.0.join(name)).unwrap();
        }
        fs::write(saved.0.join(".arriving-fedcba9876543210"), "").unwrap();
        clear(&saved.0);
        assert_eq!(saved.names().len(), 4);
        assert!(!saved.names().contains(&".arriving-0123456789abcdef".to_owned()));
        drop(arriving);
        assert_eq!(saved.names(), [".arriving-fedcba9876543210", ".arriving-notes", "mine"]);
    }
}
