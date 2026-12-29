//! Wayland clipboard integration using `wl-copy` / `wl-paste` (standard on Omarchy/Hyprland).

use crate::files::{PICTURE_MOST, paths, picture_type};
use crate::output::{Short, output, read};
use crate::wire::CLIPBOARD_MAX_BYTES;
use std::hash::{BuildHasher, RandomState};
use std::io::Write;
use std::os::unix::process::CommandExt;
use std::path::PathBuf;
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

// A program hands over what was copied in it itself, so one that is stuck never does. Not measured: a look asks four
// times at most, so it is over in 8 s, within the 15 s a Mac waits after a let go.
const LIMIT: Duration = Duration::from_secs(2);
// The types a copy is offered in: a few dozen short lines at most.
const TYPES_MOST: usize = 64 * 1024;
// The addresses of the most files a transfer carries, at 160 bytes each.
const LIST_MOST: usize = 16 << 20;
const LIST: &str = "text/uri-list";
const PNG: &str = "image/png";
// How a password manager marks what it copied, by the sign KDE's clipboard goes by.
const PRIVATE: &str = "x-kde-passwordManagerHint";
const TEXT: [&str; 4] = ["text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING"];

/// The text copied on this computer, up to Echo's 256 KiB.
pub fn read_text() -> Option<String> {
    text(read_bytes(text_type(&types()?)?).ok()?)
}

/// What is copied on this computer, for a device that uses it.
#[derive(Debug, Hash, PartialEq, Eq)]
pub enum Shareable {
    Text(String),
    /// Files, none when there are too many to list.
    Files(Vec<PathBuf>),
    /// A PNG.
    Picture(Vec<u8>),
}

/// What is copied on this computer, to give to another: none for what a password manager copied.
pub fn shareable() -> Option<Shareable> {
    let offered = types()?;
    if is_private(&offered) {
        return None;
    }
    let is_offered = |kind| offered.lines().any(|line| line == kind);
    // Files first, as they are offered as text too: their paths. A link is a list as well, but of no files.
    let files = match is_offered(LIST).then(|| read_most(LIST, LIST_MOST)) {
        Some(Ok(list)) => paths(&list),
        Some(Err(Short::TooMuch(_))) => Some(Vec::new()),
        Some(Err(Short::Failed)) => return None,
        None => None,
    };
    let copy = if let Some(files) = files {
        Shareable::Files(files)
    } else {
        let text = match text_type(&offered) {
            Some(kind) => Some(text(read_bytes(kind).ok()?)?),
            None => None,
        };
        match text {
            Some(text) if !(is_offered(PNG) && is_address(&text)) => Shareable::Text(text),
            // A picture copied from a page may come with its address.
            _ if is_offered(PNG) => {
                let picture = read_most(PNG, PICTURE_MOST as usize).ok()?;
                (picture_type(&picture) == Some(PNG)).then_some(Shareable::Picture(picture))?
            }
            _ => return None,
        }
    };
    // Asked again, as something else may have been copied meanwhile.
    (!is_private(&types()?)).then_some(copy)
}

/// Why what is copied here can't go to another computer.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Why {
    /// A password manager copied it.
    Private,
    TooLong,
    /// The program it was copied in doesn't hand it over.
    Unreadable,
}

/// What is copied on this computer, to send to another.
#[derive(Debug, PartialEq, Eq)]
pub enum Copied {
    /// No text.
    Nothing,
    Text(String),
    /// Text that can't go, and what tells it from another.
    Kept(Why, Vec<u8>),
}

pub fn copied() -> Copied {
    let Some(offered) = types() else { return Copied::Nothing };
    let Some(kind) = text_type(&offered) else { return Copied::Nothing };
    let read = read_bytes(kind);
    // Asked before and after, as something else may have been copied while the text was read.
    let Some(after) = types() else { return Copied::Nothing };
    let private = is_private(&offered) || is_private(&after);
    match read {
        Ok(bytes) | Err(Short::TooMuch(bytes)) if private => Copied::Kept(Why::Private, bytes),
        Err(Short::Failed) if private => Copied::Kept(Why::Private, offered.into_bytes()),
        Ok(bytes) => text(bytes).map_or(Copied::Nothing, Copied::Text),
        Err(Short::TooMuch(bytes)) => Copied::Kept(Why::TooLong, bytes),
        Err(Short::Failed) => Copied::Kept(Why::Unreadable, offered.into_bytes()),
    }
}

/// The last copy that is on both computers, or that was said not to go, so that it isn't sent again over a newer one
/// on the other. Only its hash is kept.
#[derive(Default)]
pub struct Crossed {
    hashes: RandomState,
    last: Option<u64>,
}

impl Crossed {
    /// Takes a copy as the last one. Whether it is another than the one before.
    pub fn take(&mut self, copy: &[u8]) -> bool {
        let hash = self.hashes.hash_one(copy);
        self.last.replace(hash) != Some(hash)
    }
}

fn text(bytes: Vec<u8>) -> Option<String> {
    String::from_utf8(bytes).ok().filter(|text| !text.is_empty())
}

fn read_bytes(kind: &str) -> Result<Vec<u8>, Short> {
    read_most(kind, CLIPBOARD_MAX_BYTES)
}

fn read_most(kind: &str, most: usize) -> Result<Vec<u8>, Short> {
    output("wl-paste", &["--no-newline", "--type", kind], most, LIMIT)
}

fn types() -> Option<String> {
    String::from_utf8(output("wl-paste", &["--list-types"], TYPES_MOST, LIMIT).ok()?).ok()
}

// One web address and nothing else.
fn is_address(text: &str) -> bool {
    let text = text.trim();
    (text.starts_with("https://") || text.starts_with("http://")) && !text.contains(char::is_whitespace)
}

fn is_private(offered: &str) -> bool {
    offered.lines().any(|line| line == PRIVATE)
}

// The type to ask for text as, of those a copy is offered in.
fn text_type(offered: &str) -> Option<&'static str> {
    TEXT.into_iter().find(|kind| offered.lines().any(|line| line == *kind))
}

/// Puts text another device copied on the clipboard here.
pub fn write_text(text: &str) {
    write("text/plain;charset=utf-8", text.as_bytes());
}

/// Puts one thing on the clipboard, of this type: whether it is there.
pub fn write(kind: &str, bytes: &[u8]) -> bool {
    let Ok(mut child) = Command::new("wl-copy")
        .args(["--type", kind])
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
    else {
        return false;
    };
    let is_written = child.stdin.take().is_some_and(|mut stdin| stdin.write_all(bytes).is_ok());
    // `wl-copy` leaves a copy of itself to hand it over, and ends at once.
    child.wait().is_ok_and(|ended| ended.success()) && is_written
}

/// Puts files on the clipboard: whether they are there. Echo's own program hands them over, `echo-linux offer`.
pub fn write_files(addresses: &[String]) -> bool {
    // The program running now, also where an update has put another in its place.
    let Ok(mut child) = Command::new("/proc/self/exe")
        .arg("offer")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .process_group(0)
        .spawn()
    else {
        return false;
    };
    let list = addresses.join("\n");
    let is_written = child.stdin.take().is_some_and(|mut stdin| stdin.write_all(list.as_bytes()).is_ok());
    // It says a line once they are there, and nothing when it ends without that.
    let said = child.stdout.take().and_then(|out| read(out, 1, Instant::now() + LIMIT).ok());
    let is_there = is_written && said.as_deref() == Some(b"\n");
    if !is_there {
        let _ = child.kill();
    }
    std::thread::spawn(move || child.wait());
    is_there
}

#[cfg(test)]
mod tests {
    use super::{Crossed, is_address, is_private, text_type};

    #[test]
    fn only_an_address_alone_gives_way_to_its_picture() {
        assert!(is_address("https://example.org/a.png\n"));
        assert!(!is_address("see https://example.org/a.png") && !is_address("http://a.org http://b.org"));
    }

    #[test]
    fn a_copy_is_read_only_as_plain_text() {
        assert_eq!(text_type("text/plain\ntext/plain;charset=utf-8\nSTRING\n"), Some("text/plain;charset=utf-8"));
        assert_eq!(text_type("image/png\ntext/html\n"), None);
    }

    #[test]
    fn what_a_password_manager_copied_is_private() {
        assert!(is_private("text/plain\nx-kde-passwordManagerHint\n"));
        assert!(!is_private("text/plain\n"));
    }

    #[test]
    fn a_copy_crosses_once_until_another_does() {
        let mut crossed = Crossed::default();
        assert!(crossed.take(b"here"));
        assert!(!crossed.take(b"here"));
        // Copied on the other computer and brought here, it doesn't go back; the older one, copied again, does.
        assert!(crossed.take(b"there"));
        assert!(!crossed.take(b"there"));
        assert!(crossed.take(b"here"));
    }
}
