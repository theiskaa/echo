//! Files and pictures another device pastes here: where they wait, and what goes on the clipboard for them.

use super::places::is_random;
use crate::identity::data_dir;
use std::ffi::OsString;
use std::fs;
use std::io;
use std::os::unix::ffi::{OsStrExt, OsStringExt};
use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime};

/// The most bytes of a picture, which is held in memory, as `HeldPicture.longest`.
pub const PICTURE_MOST: u64 = 64 << 20;
// How long pasted files are kept, and how many bytes of them, as `Keeping` has it: a copy holds only where they are,
// and a program that took one may read them later.
const LONGEST: Duration = Duration::from_secs(7 * 24 * 60 * 60);
const MOST: u64 = 10_000_000_000;
// What came within this may still be being read, however many bytes there are. Not measured: longer than a program
// takes to copy the most that is kept from most disks.
const SETTLES: Duration = Duration::from_secs(60 * 60);

/// Where pasted files wait, beside the key.
pub fn pasted_folder() -> Option<PathBuf> {
    data_dir().ok().map(|data| data.join("pasted"))
}

/// What another device copied, to put on the clipboard here.
#[derive(Debug, PartialEq, Eq)]
pub enum Copy {
    Files(Vec<PathBuf>),
    /// A picture, and its type.
    Picture(&'static str, Vec<u8>),
}

/// The type of a picture other programs here take: none for one of a kind they don't, as an iPhone's HEIC.
pub fn picture_type(bytes: &[u8]) -> Option<&'static str> {
    if bytes.starts_with(b"\x89PNG\r\n\x1a\n") {
        Some("image/png")
    } else if bytes.starts_with(&[0xFF, 0xD8, 0xFF]) {
        Some("image/jpeg")
    } else {
        None
    }
}

/// Files' addresses, as a copy of files lists them.
pub fn addresses(paths: &[PathBuf]) -> Vec<String> {
    let address = |path: &PathBuf| {
        let bytes = path.as_os_str().as_bytes();
        bytes.iter().fold("file://".to_owned(), |address, byte| match byte {
            byte if byte.is_ascii_alphanumeric() || b"/-._~".contains(byte) => {
                address + char::from(*byte).encode_utf8(&mut [0])
            }
            byte => address + &format!("%{byte:02X}"),
        })
    };
    paths.iter().map(address).collect()
}

/// Where the files are that a list of addresses, as a copy of files gives it, says: none when it is of anything but
/// files on this computer.
pub fn paths(list: &[u8]) -> Option<Vec<PathBuf>> {
    let lines = list.split(|byte| *byte == b'\n').map(<[u8]>::trim_ascii);
    let mut lines = lines.filter(|line| !line.is_empty() && !line.starts_with(b"#")).peekable();
    lines.peek()?;
    lines.map(path).collect()
}

fn path(address: &[u8]) -> Option<PathBuf> {
    let rest = address.strip_prefix(b"file://")?;
    let mut rest = rest.strip_prefix(b"localhost").unwrap_or(rest);
    let mut path = Vec::new();
    while let [first, after @ ..] = rest {
        rest = after;
        if *first != b'%' {
            path.push(*first);
            continue;
        }
        let (digits, after) = after.split_first_chunk::<2>()?;
        let digit = |digit: u8| char::from(digit).to_digit(16);
        path.push((digit(digits[0])? * 16 + digit(digits[1])?) as u8);
        rest = after;
    }
    // One with another computer's name before the path isn't here.
    let path = PathBuf::from(OsString::from_vec(path));
    path.is_absolute().then_some(path)
}

struct Kept {
    name: String,
    made: SystemTime,
    bytes: u64,
}

/// Removes pasted files that were kept for long enough.
pub fn tidy(folder: &Path) {
    let Ok(entries) = fs::read_dir(folder) else { return };
    let kept = entries.flatten().filter_map(|entry| {
        let name = entry.file_name().into_string().ok().filter(|name| is_random(name))?;
        let made = fs::symlink_metadata(entry.path()).ok()?.modified().ok()?;
        Some(Kept { bytes: size(&entry.path()).unwrap_or(0), name, made })
    });
    for name in stale(kept.collect(), SystemTime::now()) {
        let _ = fs::remove_dir_all(folder.join(name));
    }
}

// The bytes of what is in a folder, links not followed.
fn size(folder: &Path) -> io::Result<u64> {
    let mut bytes = 0;
    for entry in fs::read_dir(folder)? {
        let entry = entry?;
        bytes += if entry.file_type()?.is_dir() { size(&entry.path())? } else { entry.metadata()?.len() };
    }
    Ok(bytes)
}

// The newest is kept whatever its size.
fn stale(mut kept: Vec<Kept>, now: SystemTime) -> Vec<String> {
    kept.sort_by_key(|kept| std::cmp::Reverse(kept.made));
    let mut total = 0u64;
    let mut is_full = false;
    let mut stale = Vec::new();
    for (index, one) in kept.into_iter().enumerate() {
        let sum = total.saturating_add(one.bytes);
        is_full |= index > 0 && sum > MOST;
        let is_older = |than| now.duration_since(one.made).is_ok_and(|age| age > than);
        if (is_full && is_older(SETTLES)) || is_older(LONGEST) {
            stale.push(one.name);
        } else {
            total = sum;
        }
    }
    stale
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_picture_is_known_by_how_it_begins() {
        assert_eq!(picture_type(b"\x89PNG\r\n\x1a\n...."), Some("image/png"));
        assert_eq!(picture_type(&[0xFF, 0xD8, 0xFF, 0xE0]), Some("image/jpeg"));
        assert_eq!(picture_type(b"\0\0\0\x18ftypheic"), None);
    }

    #[test]
    fn an_address_says_every_letter_that_isnt_plain_by_its_bytes() {
        let paths = [PathBuf::from("/home/a/my notes #1.txt"), PathBuf::from("/é%")];
        assert_eq!(addresses(&paths), ["file:///home/a/my%20notes%20%231.txt", "file:///%C3%A9%25"]);
        assert_eq!(super::paths(addresses(&paths).join("\r\n").as_bytes()), Some(paths.to_vec()));
    }

    #[test]
    fn only_a_list_of_files_here_is_one_of_files() {
        let one = |list: &str| paths(list.as_bytes()).map(|paths| paths[0].display().to_string());
        assert_eq!(one("# made by a program\r\nfile://localhost/a%2Fb\r\n"), Some("/a/b".to_owned()));
        assert_eq!(one("file:///a\nhttps://example.com\n"), None);
        for list in ["", "\r\n", "file://other/a", "file:///%4", "file:///%zz", "file://", "/a"] {
            assert_eq!(one(list), None, "{list:?}");
        }
    }

    #[test]
    fn pasted_files_are_kept_a_week_and_to_ten_gigabytes() {
        let now = SystemTime::now();
        let day = Duration::from_secs(24 * 60 * 60);
        let kept = |days: u32, bytes| Kept { name: days.to_string(), made: now - day * days, bytes };
        assert_eq!(stale(vec![kept(8, 1), kept(6, 1), kept(0, 1)], now), ["8"]);
        assert_eq!(stale(vec![kept(1, MOST), kept(2, 0), kept(0, 1)], now), ["1", "2"]);
        assert_eq!(stale(vec![kept(1, 1), kept(0, MOST * 2)], now), ["1"]);
        // One that may still be being read stays, and counts.
        assert_eq!(stale(vec![kept(1, 1), kept(0, MOST), kept(0, MOST)], now), ["1"]);
    }
}
