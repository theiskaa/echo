//! What is copied here. `wl-copy` and `wl-paste` carry text and pictures, `echo-linux offer` hands over files, and
//! `Changes` counts the copies made meanwhile.

use crate::changes::{Change, Changes, KEPT_AGAIN};
use crate::files::{LIST, LIST_MOST, PICTURE_MOST, addresses, paths, picture_type};
use crate::output::{Short, output, read};
use crate::wire::CLIPBOARD_MAX_BYTES;
use std::fs;
use std::hash::{BuildHasher, RandomState};
use std::io::Write;
use std::os::unix::fs::MetadataExt;
use std::os::unix::process::CommandExt;
use std::path::PathBuf;
use std::process::{Command, Stdio};
use std::sync::{Arc, Mutex, MutexGuard, OnceLock, PoisonError};
use std::time::{Duration, Instant};
use tracing::warn;

// A program hands over what was copied in it itself, so one that is stuck never does. Not measured: a look asks five
// times at most, so it is over in 10 s, within the 15 s a Mac waits after a let go.
const LIMIT: Duration = Duration::from_secs(2);
// The types a copy is offered in: a few dozen short lines at most.
const TYPES_MOST: usize = 64 * 1024;
const PNG: &str = "image/png";
// How a password manager marks what it copied, by the sign KDE's clipboard goes by.
const PRIVATE: &str = "x-kde-passwordManagerHint";
const TEXT: [&str; 4] = ["text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING"];

/// The text copied on this computer, up to Echo's 256 KiB.
pub fn read_text() -> Option<String> {
    text(read_bytes(text_type(&types()?)?).ok()?)
}

/// A copy that can go to another computer.
#[derive(Debug, Hash, PartialEq, Eq)]
pub enum Shareable {
    Text(String),
    Files(Files),
    /// Copied here it is a PNG, and copied elsewhere of a kind programs here take.
    Picture(Vec<u8>),
}

/// Files that were copied, and what tells them from themselves once they change: another copy, then.
#[derive(Debug, Hash, PartialEq, Eq)]
pub struct Files {
    /// None of them when there are too many to list.
    pub paths: Vec<PathBuf>,
    changes: Vec<Option<(i64, i64, u64)>>,
}

impl Files {
    pub fn new(paths: Vec<PathBuf>) -> Self {
        let change = |path| fs::metadata(path).ok().map(|look| (look.mtime(), look.mtime_nsec(), look.len()));
        let changes = paths.iter().map(change).collect();
        Self { paths, changes }
    }
}

/// What is copied on this computer, to give to another: none for what a password manager copied.
pub fn shareable() -> Option<Shareable> {
    let offered = types()?;
    if is_private(&offered) {
        return None;
    }
    let copy = read_copy(&offered, true).ok()??;
    // Asked again, as something else may have been copied meanwhile.
    (!is_private(&types()?)).then_some(copy)
}

// What is offered in these types: none for what never goes. Else why it can't, and what tells it from another.
fn read_copy(offered: &str, with_pictures: bool) -> Result<Option<Shareable>, (Why, Vec<u8>)> {
    let is_offered = |kind| offered.lines().any(|line| line == kind);
    let kept = |short, too_much| match short {
        Short::TooMuch(bytes) => (too_much, bytes),
        Short::Failed => (Why::Unreadable, offered.as_bytes().to_vec()),
    };
    // Files first, as they are offered as text too: their paths. A link is a list as well, but of no files.
    if is_offered(LIST) {
        let files = match read_most(LIST, LIST_MOST) {
            Ok(list) => paths(&list),
            // None of them: `Walk` says of an empty list that it is too many.
            Err(Short::TooMuch(_)) => Some(Vec::new()),
            Err(short) => return Err(kept(short, Why::Unreadable)),
        };
        if let Some(files) = files {
            return Ok(Some(Shareable::Files(Files::new(files))));
        }
    }
    let has_picture = with_pictures && is_offered(PNG);
    if let Some(kind) = text_type(offered) {
        let read = text(read_bytes(kind).map_err(|short| kept(short, Why::TooLong))?);
        // A picture copied from a page may come with its address.
        if !has_picture || !read.as_deref().is_some_and(is_address) {
            return Ok(read.map(Shareable::Text));
        }
    }
    if !has_picture {
        return Ok(None);
    }
    let read = read_most(PNG, PICTURE_MOST as usize).map_err(|short| kept(short, Why::TooBig))?;
    Ok((picture_type(&read) == Some(PNG)).then_some(Shareable::Picture(read)))
}

/// Why what is copied here can't go to another computer.
#[derive(Clone, Copy, Debug, Hash, PartialEq, Eq)]
pub enum Why {
    /// A password manager copied it.
    Private,
    TooLong,
    /// A picture.
    TooBig,
    /// The program it was copied in doesn't hand it over.
    Unreadable,
}

/// What is copied on this computer, to send to another.
#[derive(Debug, Hash, PartialEq, Eq)]
pub enum Copied {
    /// Nothing that ever goes.
    Nothing,
    Goes(Shareable),
    /// What can't go, and what tells it from another.
    Kept(Why, Vec<u8>),
}

/// What is copied here. A picture is nothing unless asked for `with_pictures`: it takes the longest to be handed over.
pub fn copied(with_pictures: bool) -> Copied {
    let Some(offered) = types() else { return Copied::Nothing };
    let read = read_copy(&offered, with_pictures);
    // Asked before and after, as something else may have been copied while it was read.
    let Some(after) = types() else { return Copied::Nothing };
    let private = is_private(&offered) || is_private(&after);
    match read {
        Ok(None) => Copied::Nothing,
        Ok(Some(Shareable::Text(text))) if private => Copied::Kept(Why::Private, text.into_bytes()),
        Ok(Some(_)) if private => Copied::Kept(Why::Private, offered.into_bytes()),
        Err((_, bytes)) if private => Copied::Kept(Why::Private, bytes),
        Ok(Some(copy)) => Copied::Goes(copy),
        Err((why, bytes)) => Copied::Kept(why, bytes),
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
    /// Takes a copy as the last one: what tells it from others, if it is another than the one before. All but text is
    /// another each time something is copied here, by how many copies were `made`: what changed deep in a folder can't
    /// be seen in it.
    pub fn take(&mut self, copy: &Copied, made: u64) -> Option<u64> {
        let made = (!matches!(copy, Copied::Goes(Shareable::Text(_)))).then_some(made);
        let hash = self.hashes.hash_one((copy, made));
        (self.last.replace(hash) != Some(hash)).then_some(hash)
    }

    /// A copy didn't get there after all, so it may go again, unless another crossed since.
    pub fn missed(&mut self, copy: Option<u64>) {
        self.last.take_if(|last| Some(*last) == copy);
    }
}

/// The clipboard here during a visit: what comes from the other computer never takes the place of something copied
/// here since.
#[derive(Default)]
pub struct Here {
    // None until it counts, and where the compositor doesn't let it.
    changes: OnceLock<Changes>,
    ours: Mutex<Ours>,
    // Held through a write, one at a time.
    writes: Mutex<()>,
}

// How many of the changes seen so far were Echo's own, and when it last wrote.
#[derive(Default)]
struct Ours {
    seen: u64,
    own: u64,
    is_writing: bool,
    at: Option<Instant>,
}

/// What became of what was to go on the clipboard here.
#[derive(Debug, PartialEq, Eq)]
pub enum Put {
    Placed,
    /// Something was copied here since.
    Newer,
    /// It was no longer to go.
    Withdrawn,
    NotWritten,
}

impl Ours {
    // How many copies were made here by others.
    fn made(&mut self, change: Change) -> u64 {
        if change.count > self.seen {
            // What Echo wrote is offered once more by a program that keeps copies.
            if self.is_writing || self.at.is_some_and(|at| change.at <= at + KEPT_AGAIN) {
                self.own += change.count - self.seen;
            }
            self.seen = change.count;
        }
        self.seen - self.own
    }

    fn wrote(&mut self, change: Change) {
        self.made(change);
        (self.is_writing, self.at) = (false, Some(Instant::now()));
    }
}

impl Here {
    /// Counts what is copied here from about now on.
    pub fn new() -> Arc<Self> {
        let here = Arc::new(Self::default());
        let counting = here.clone();
        // It ends at once: the compositor is asked beside the visit, which doesn't wait for it.
        std::thread::spawn(move || match Changes::start(|| ()) {
            Ok(changes) => drop(counting.changes.set(changes)),
            Err(error) => warn!("What is copied here isn't counted: {error:#}"),
        });
        here
    }

    fn ours(&self) -> MutexGuard<'_, Ours> {
        self.ours.lock().unwrap_or_else(PoisonError::into_inner)
    }

    /// How many copies were made here so far.
    pub fn made(&self) -> u64 {
        self.changes.get().map_or(0, |changes| self.ours().made(changes.heard()))
    }

    /// Writes what came, unless more was copied here than had been `since`, or it doesn't go any more, asked last.
    pub fn put(&self, since: u64, goes: impl FnOnce() -> bool, write: impl FnOnce() -> bool) -> Put {
        let _one = self.writes.lock().unwrap_or_else(PoisonError::into_inner);
        let changes = self.changes.get();
        // Asked before the lock, which a let go may wait for.
        let last = changes.map(Changes::last);
        if last.is_some_and(|last| self.ours().made(last) != since) {
            return Put::Newer;
        }
        if !goes() {
            return Put::Withdrawn;
        }
        self.ours().is_writing = true;
        let is_written = write();
        if let Some(last) = changes.map(Changes::last) {
            self.ours().wrote(last);
        }
        if is_written { Put::Placed } else { Put::NotWritten }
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
pub fn write_text(text: &str) -> bool {
    write("text/plain;charset=utf-8", text.as_bytes())
}

/// Puts what another device copied on the clipboard here: whether it is there.
pub fn write_copy(copy: &Shareable) -> bool {
    match copy {
        Shareable::Text(text) => write_text(text),
        Shareable::Files(files) => write_files(&addresses(&files.paths)),
        Shareable::Picture(bytes) => picture_type(bytes).is_some_and(|kind| write(kind, bytes)),
    }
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
    use super::*;
    use crate::files::tests::Saved;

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
        let [here, there] = ["here", "there"].map(|text| Copied::Goes(Shareable::Text(text.to_owned())));
        assert!(crossed.take(&here, 0).is_some());
        assert!(crossed.take(&here, 0).is_none());
        // Copied on the other computer and brought here, it doesn't go back; the older one, copied again, does.
        assert!(crossed.take(&there, 0).is_some());
        assert!(crossed.take(&there, 0).is_none());
        let last = crossed.take(&here, 0);
        crossed.missed(last);
        assert!(crossed.take(&here, 0).is_some());
        assert!(crossed.take(&there, 0).is_some());
        crossed.missed(last);
        assert!(crossed.take(&there, 0).is_none());
    }

    #[test]
    fn files_that_changed_are_another_copy() {
        let saved = Saved::new();
        let file = saved.0.join("a");
        let copied = || Copied::Goes(Shareable::Files(Files::new(vec![file.clone()])));
        let mut crossed = Crossed::default();
        fs::write(&file, "one").unwrap();
        assert!(crossed.take(&copied(), 1).is_some() && crossed.take(&copied(), 1).is_none());
        fs::write(&file, "three").unwrap();
        assert!(crossed.take(&copied(), 1).is_some());
        // Copied again, as after a change further in than can be seen. The same text is still the same.
        assert!(crossed.take(&copied(), 2).is_some());
        let text = Copied::Goes(Shareable::Text("a".to_owned()));
        assert!(crossed.take(&text, 2).is_some() && crossed.take(&text, 3).is_none());
    }

    #[test]
    fn what_echo_wrote_isnt_taken_for_a_copy_made_here() {
        let now = Instant::now();
        let mut ours = Ours::default();
        assert_eq!(ours.made(Change { count: 2, at: now }), 2);
        ours.is_writing = true;
        // A let go meanwhile counts too.
        assert_eq!(ours.made(Change { count: 3, at: now }), 2);
        ours.wrote(Change { count: 3, at: now });
        // Offered again by a program that keeps copies, then copied here.
        assert_eq!(ours.made(Change { count: 4, at: now }), 2);
        assert_eq!(ours.made(Change { count: 5, at: Instant::now() + KEPT_AGAIN * 2 }), 3);
    }
}
