//! What is copied on this computer while a device uses it: sent to the device, or offered when it is files or a
//! picture, but for what it gave itself. The clipboard is read on a thread of its own, as the program that holds a
//! copy hands it over itself and may be stuck.

use crate::changes::{Change, Changes, KEPT_AGAIN};
use crate::clipboard::{self, Files, Shareable};
use crate::files::{Copy, Offered, Offers, Walk, addresses};
use crate::wire::{ControlMessage, FilePurpose, Notice};
use anyhow::{Context, Result};
use std::hash::{BuildHasher, RandomState};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::time::{Duration, Instant};
use tokio::sync::mpsc::UnboundedSender;
use tracing::info;

/// Why the clipboard is looked at.
enum Look {
    Changed,
    // The device let go, and may be waiting for what was copied.
    LetGo(Instant),
}

// How long after a let go a viewer takes files, less a second for the way, as `BringRule.within`.
const WITHIN: Duration = Duration::from_secs(14);

/// What was last known to be copied here, which the device has, gave or isn't to have.
struct Known {
    // Only what tells it from another.
    copy: Option<u64>,
    signs: RandomState,
    // How many changes of the clipboard there had been as it was noted, and when that was.
    changes: u64,
    at: Instant,
    // How many times the device gave its own: what was being read meanwhile may be from before.
    given: u64,
}

impl Known {
    fn new(changes: u64) -> Self {
        Self { copy: None, signs: RandomState::new(), changes, at: Instant::now(), given: 0 }
    }

    fn note(&mut self, copy: Option<u64>, changes: u64) {
        (self.copy, self.changes, self.at) = (copy, changes, Instant::now());
    }

    // It is to go again.
    fn forget(&mut self) {
        (self.copy, self.changes) = (None, u64::MAX);
    }

    // The same thing copied once more is another copy, but not files that were only edited since.
    fn is_new(&self, copy: Option<u64>, change: Change) -> bool {
        change.count != self.changes && (copy != self.copy || change.at > self.at + KEPT_AGAIN)
    }
}

pub struct Copies {
    looks: Sender<Look>,
    known: Arc<Mutex<Known>>,
    offers: Arc<Offers>,
    changes: Arc<Changes>,
}

impl Copies {
    /// Starts looking. With `watches` the device is sent each copy as it is made, not only as it lets go. Nothing is
    /// sent while this computer is `locked`. Files and pictures are only offered.
    pub fn start(
        say: UnboundedSender<ControlMessage>,
        watches: bool,
        locked: Arc<AtomicBool>,
        offers: Arc<Offers>,
    ) -> Result<Self> {
        let (looks, asked) = channel();
        let made = looks.clone();
        let changes = Arc::new(Changes::start(move || {
            if watches {
                let _ = made.send(Look::Changed);
            }
        })?);
        let known = Arc::new(Mutex::new(Known::new(changes.last().count)));
        let counts = Arc::downgrade(&changes);
        let last = move || counts.upgrade().map(|changes| changes.last());
        let (reads, stands) = (known.clone(), offers.clone());
        std::thread::Builder::new()
            .name("echo-clipboard".into())
            .spawn(move || run(&asked, &reads, &stands, &say, clipboard::shareable, last, &locked))
            .context("starting the clipboard's thread")?;
        Ok(Self { looks, known, offers, changes })
    }

    /// What the device copied becomes what is copied here.
    pub fn give(&self, text: &str) {
        let sign = signs(&self.known).hash_one(Shareable::Text(text.to_owned()));
        // Held until it is on the clipboard, so no reading begins before.
        let mut known = lock(&self.known);
        known.given += 1;
        self.offers.passed();
        clipboard::write_text(text);
        known.note(Some(sign), self.changes.last().count);
    }

    /// Files or a picture the device copied become what is copied here: whether they are.
    pub fn take(&self, copy: Copy) -> bool {
        let (copy, kind) = match copy {
            Copy::Files(paths) => (Shareable::Files(Files::new(paths)), ""),
            Copy::Picture(kind, bytes) => (Shareable::Picture(bytes), kind),
        };
        let sign = signs(&self.known).hash_one(&copy);
        let mut known = lock(&self.known);
        known.given += 1;
        self.offers.passed();
        let is_written = match &copy {
            Shareable::Files(files) => clipboard::write_files(&addresses(&files.paths)),
            Shareable::Picture(bytes) => clipboard::write(kind, bytes),
            Shareable::Text(_) => false,
        };
        if is_written {
            known.note(Some(sign), self.changes.last().count);
        }
        is_written
    }

    /// The device let go: it is sent what was copied since, or told that nothing was.
    pub fn let_go(&self) {
        let _ = self.looks.send(Look::LetGo(Instant::now()));
    }
}

fn lock(known: &Mutex<Known>) -> MutexGuard<'_, Known> {
    known.lock().unwrap_or_else(PoisonError::into_inner)
}

// A large copy takes a while to be told from another, which is done without the lock: the input waits for that.
fn signs(known: &Mutex<Known>) -> RandomState {
    lock(known).signs.clone()
}

fn run(
    asked: &Receiver<Look>,
    known: &Mutex<Known>,
    offers: &Offers,
    say: &UnboundedSender<ControlMessage>,
    read: impl Fn() -> Option<Shareable>,
    last: impl Fn() -> Option<Change>,
    locked: &AtomicBool,
) {
    let signs = signs(known);
    // How many times the device has let go, and whether it was told of files that can't go.
    let (mut heard, mut told) = (0u32, false);
    for look in asked {
        let ends = if let Look::LetGo(at) = look { at } else { Instant::now() } + WITHIN;
        let before = offers.count();
        if offers.goes_again() {
            lock(known).forget();
        }
        // None once the session is over.
        let Some(change) = last() else { break };
        let (given, changes) = {
            let known = lock(known);
            (known.given, known.changes)
        };
        let reads = change.count != changes && !locked.load(Ordering::Relaxed);
        let now = if reads { read() } else { None };
        let sign = now.as_ref().map(|copy| signs.hash_one(copy));
        let is_new = lock(known).is_new(sign, change);
        let stops = || {
            locked.load(Ordering::Relaxed) || lock(known).given != given || Instant::now() > ends
        };
        let word = now.filter(|_| is_new).map(|copy| Word::of(copy, stops));

        let mut known = lock(known);
        let word = word.filter(|_| known.given == given && !locked.load(Ordering::Relaxed));
        let mut is_heard = word.is_some();
        let said = match word {
            Some(Word::Text(text)) => {
                offers.withdraw(before);
                Some(ControlMessage::Clipboard(text))
            }
            Some(Word::Offer(offered)) => {
                let said = offers.stand(offered, before);
                // Left for the next look when it gave way to files dragged out.
                is_heard = said.is_some();
                said
            }
            Some(Word::CantGo) => {
                info!("Files copied here can't all be read, or are too many to offer");
                offers.withdraw(before);
                (!std::mem::replace(&mut told, true)).then_some(ControlMessage::Notice(Notice::FilesUnreadable))
            }
            None => None,
        };
        if is_heard {
            known.note(sign, change.count);
        } else if sign.is_some() && sign == known.copy {
            known.changes = change.count;
        }
        let is_let_go = matches!(look, Look::LetGo(_));
        heard = heard.wrapping_add(u32::from(is_let_go));
        if let Some(said) = said.or(is_let_go.then_some(ControlMessage::NothingCopied { heard })) {
            let _ = say.send(said);
        }
    }
}

// What the device is told of a copy.
enum Word {
    Text(String),
    Offer(Offered),
    CantGo,
}

impl Word {
    fn of(copy: Shareable, stops: impl Fn() -> bool) -> Self {
        let (purpose, walk) = match copy {
            Shareable::Text(text) => return Self::Text(text),
            Shareable::Files(files) => (FilePurpose::PastedFiles, Walk::new(&files.paths, stops).ok()),
            Shareable::Picture(png) => (FilePurpose::PastedPicture, Some(Walk::picture(png))),
        };
        walk.map_or(Self::CantGo, |walk| Self::Offer(Offered { purpose, at: (0, 0), walk }))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::files::tests::Saved;
    use std::cell::RefCell;
    use tokio::sync::mpsc::unbounded_channel;

    fn text(text: &str) -> Option<Shareable> {
        Some(Shareable::Text(text.to_owned()))
    }

    // One look: at how many changes there have been, the last of them long after the look before or right after it, and
    // at what the clipboard holds.
    struct Step(Look, u64, bool, Option<Shareable>);

    const LATER: bool = true;
    const AT_ONCE: bool = false;

    fn made(count: u64, held: Option<Shareable>) -> Step {
        Step(Look::Changed, count, LATER, held)
    }

    fn let_go(count: u64, held: Option<Shareable>) -> Step {
        Step(Look::LetGo(Instant::now()), count, LATER, held)
    }

    // What is said of these looks. `meanwhile` runs during each read.
    fn said(steps: Vec<Step>, meanwhile: impl Fn(&Mutex<Known>, &AtomicBool, &Offers)) -> Vec<ControlMessage> {
        let (asks, asked) = channel();
        let mut changes = Vec::new();
        for Step(look, count, is_later, held) in steps {
            asks.send(look).unwrap();
            changes.push((count, is_later, held));
        }
        drop(asks);
        let (say, mut heard) = unbounded_channel();
        let (known, offers) = (Mutex::new(Known::new(0)), Offers::default());
        let (changes, held, locked) = (RefCell::new(changes.into_iter()), RefCell::new(None), AtomicBool::new(false));
        let last = || {
            let (count, is_later, holds) = changes.borrow_mut().next()?;
            *held.borrow_mut() = holds;
            let after = if is_later { KEPT_AGAIN * 2 } else { Duration::ZERO };
            Some(Change { count, at: lock(&known).at + after })
        };
        let read = || {
            meanwhile(&known, &locked, &offers);
            held.borrow_mut().take()
        };
        run(&asked, &known, &offers, &say, read, last, &locked);
        std::iter::from_fn(|| heard.try_recv().ok()).collect()
    }

    fn nothing(heard: u32) -> ControlMessage {
        ControlMessage::NothingCopied { heard }
    }

    #[test]
    fn a_copy_is_sent_once_and_never_one_from_before_the_device_came() {
        let new = || ControlMessage::Clipboard("new".to_owned());
        let steps = vec![let_go(0, text("old")), made(1, text("new")), let_go(1, text("new")), let_go(2, text("new"))];
        // Copied once more, it goes once more.
        assert_eq!(said(steps, |_, _, _| {}), [nothing(1), new(), nothing(2), new()]);
        // A program that keeps copies offers it again right after it was made.
        let steps = vec![made(1, text("new")), Step(Look::Changed, 2, AT_ONCE, text("new")), let_go(2, text("new"))];
        assert_eq!(said(steps, |_, _, _| {}), [new(), nothing(1)]);
    }

    #[test]
    fn a_copy_that_cant_be_read_is_answered_as_nothing_copied() {
        let steps = vec![let_go(1, None), let_go(1, text("read"))];
        assert_eq!(said(steps, |_, _, _| {}), [nothing(1), ControlMessage::Clipboard("read".to_owned())]);
    }

    #[test]
    fn a_locked_computer_sends_no_copy() {
        let locks = |_: &Mutex<Known>, locked: &AtomicBool, _: &Offers| locked.store(true, Ordering::Relaxed);
        assert_eq!(said(vec![made(1, text("new")), let_go(1, text("new"))], locks), [nothing(1)]);
    }

    #[test]
    fn what_was_read_as_the_device_gave_its_own_copy_isnt_sent() {
        let given = |known: &Mutex<Known>, _: &AtomicBool, _: &Offers| lock(known).given += 1;
        assert_eq!(said(vec![made(1, text("from before"))], given), []);
    }

    #[test]
    fn files_are_offered_once_and_those_that_cant_go_are_told_of_once() {
        let saved = Saved::new();
        let file = saved.0.join("a");
        std::fs::write(&file, "hello").unwrap();
        let files = |name: &str| Some(Shareable::Files(Files::new(vec![saved.0.join(name)])));
        let steps =
            vec![let_go(1, files("a")), let_go(1, files("a")), let_go(2, files("gone")), let_go(3, files("lost"))];
        let said = said(steps, |_, _, _| std::fs::write(&file, "edited").unwrap());
        let offered = ControlMessage::FilesOffered {
            id: 1,
            purpose: FilePurpose::PastedFiles,
            items: 1,
            bytes: 6,
            name: "a".to_owned(),
        };
        assert_eq!(said, [offered, nothing(2), ControlMessage::Notice(Notice::FilesUnreadable), nothing(4)]);
    }

    #[test]
    fn a_copy_looked_through_too_late_for_the_let_go_isnt_offered() {
        let saved = Saved::new();
        std::fs::write(saved.0.join("a"), "").unwrap();
        let Some(long_ago) = Instant::now().checked_sub(WITHIN * 2) else { return };
        let files = Some(Shareable::Files(Files::new(vec![saved.0.join("a")])));
        let said = said(vec![Step(Look::LetGo(long_ago), 1, LATER, files)], |_, _, _| {});
        assert!(!said.iter().any(|said| matches!(said, ControlMessage::FilesOffered { .. })));
    }

    #[test]
    fn a_picture_a_lock_stopped_is_offered_again() {
        let picture = || Some(Shareable::Picture(vec![1, 2]));
        // Stopped as another copy is made.
        let stopped = |_: &Mutex<Known>, _: &AtomicBool, offers: &Offers| offers.again(1);
        let steps = vec![let_go(1, picture()), let_go(2, None), let_go(2, picture()), let_go(2, picture())];
        let ids: Vec<Option<u32>> = said(steps, stopped)
            .iter()
            .map(|said| if let ControlMessage::FilesOffered { id, .. } = said { Some(*id) } else { None })
            .collect();
        assert_eq!(ids, [Some(1), None, Some(2), None]);
    }
}
