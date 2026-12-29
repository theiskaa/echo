//! What is copied on this computer while a device uses it: sent to the device, but for what it gave itself. The
//! clipboard is read on a thread of its own, as the program that holds a copy hands it over itself and may be stuck.

use crate::clipboard;
use crate::files::{Copy, addresses};
use crate::wire::ControlMessage;
use anyhow::{Context, Result};
use std::io::{BufRead, BufReader};
use std::os::unix::process::CommandExt;
use std::process::{Child, Command, Stdio};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use tokio::sync::mpsc::UnboundedSender;
use tracing::warn;

/// Why the clipboard is looked at.
enum Look {
    Changed,
    // The device let go, and may be waiting for what was copied.
    LetGo,
}

/// The text last known to be copied here, which the device has or gave.
#[derive(Default)]
struct Known {
    text: Option<String>,
    // How many times the device gave its own: what was being read meanwhile may be from before.
    given: u64,
}

pub struct Copies {
    looks: Sender<Look>,
    known: Arc<Mutex<Known>>,
    // Says so on each change of the clipboard.
    watcher: Option<Child>,
}

impl Copies {
    /// Starts looking. With `watches` the device is sent each copy as it is made, not only as it lets go. Nothing is
    /// sent while this computer is `locked`.
    pub fn start(say: UnboundedSender<ControlMessage>, watches: bool, locked: Arc<AtomicBool>) -> Result<Self> {
        let (looks, asked) = channel();
        let known = Arc::new(Mutex::new(Known::default()));
        let reads = known.clone();
        std::thread::Builder::new()
            .name("echo-clipboard".into())
            .spawn(move || run(&asked, &reads, &say, clipboard::read_shareable_text, &locked))
            .context("starting the clipboard's thread")?;
        let watcher = if watches { watch(looks.clone()) } else { None };
        Ok(Self { looks, known, watcher })
    }

    /// What the device copied becomes what is copied here.
    pub fn give(&self, text: &str) {
        // Held until it is on the clipboard, so no reading begins before.
        let mut known = lock(&self.known);
        known.text = Some(text.to_owned());
        known.given += 1;
        clipboard::write_text(text);
    }

    /// Files or a picture the device copied become what is copied here: whether they are.
    pub fn take(&self, copy: &Copy) -> bool {
        let mut known = lock(&self.known);
        known.text = None;
        known.given += 1;
        match copy {
            Copy::Files(paths) => clipboard::write_files(&addresses(paths)),
            Copy::Picture(kind, bytes) => clipboard::write(kind, bytes),
        }
    }

    /// The device let go: it is sent what was copied since, or told that nothing was.
    pub fn let_go(&self) {
        let _ = self.looks.send(Look::LetGo);
    }
}

impl Drop for Copies {
    fn drop(&mut self) {
        if let Some(watcher) = &mut self.watcher {
            let _ = watcher.kill();
            let _ = watcher.wait();
        }
    }
}

fn lock(known: &Mutex<Known>) -> MutexGuard<'_, Known> {
    known.lock().unwrap_or_else(PoisonError::into_inner)
}

// `wl-paste` runs a command each time something is copied: one that writes a line.
fn watch(looks: Sender<Look>) -> Option<Child> {
    let mut command = Command::new("wl-paste");
    command
        .args(["--watch", "echo"])
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::null());
    // The kernel ends it with this thread, the session's own for input, however that ends.
    unsafe {
        command.pre_exec(|| {
            libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM);
            Ok(())
        });
    }
    let mut watcher = match command.spawn() {
        Ok(watcher) => watcher,
        Err(error) => {
            warn!("What is copied here is sent only as the device lets go: {error}");
            return None;
        }
    };
    let lines = BufReader::new(watcher.stdout.take()?).lines();
    std::thread::spawn(move || {
        for _ in lines.map_while(Result::ok) {
            if looks.send(Look::Changed).is_err() {
                break;
            }
        }
    });
    Some(watcher)
}

fn run(
    asked: &Receiver<Look>,
    known: &Mutex<Known>,
    say: &UnboundedSender<ControlMessage>,
    read: impl Fn() -> Option<String>,
    locked: &AtomicBool,
) {
    // What was copied here before the device came stays here.
    let before = read();
    {
        let mut known = lock(known);
        if known.given == 0 {
            known.text = before;
        }
    }
    // How many times the device has let go.
    let mut heard = 0u32;
    for look in asked {
        let given = lock(known).given;
        let now = read().filter(|_| !locked.load(Ordering::Relaxed));
        if let Look::LetGo = look {
            heard = heard.wrapping_add(1);
        }
        let mut known = lock(known);
        if known.given == given && now.is_some() && now != known.text {
            known.text.clone_from(&now);
            let _ = say.send(ControlMessage::Clipboard(now.unwrap_or_default()));
        } else if let Look::LetGo = look {
            let _ = say.send(ControlMessage::NothingCopied { heard });
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::cell::RefCell;
    use tokio::sync::mpsc::unbounded_channel;

    // What is said of these looks, the clipboard holding each of `held` in turn as it is read, the first of them
    // before the device came. `meanwhile` runs during each read.
    fn said(
        looks: Vec<Look>,
        held: &[Option<&str>],
        meanwhile: impl Fn(&Mutex<Known>, &AtomicBool),
    ) -> Vec<ControlMessage> {
        let (asks, asked) = channel();
        looks.into_iter().for_each(|look| asks.send(look).unwrap());
        drop(asks);
        let (say, mut heard) = unbounded_channel();
        let known = Mutex::new(Known::default());
        let (held, locked) = (RefCell::new(held.iter()), AtomicBool::new(false));
        let read = || {
            meanwhile(&known, &locked);
            held.borrow_mut().next().copied().flatten().map(str::to_owned)
        };
        run(&asked, &known, &say, read, &locked);
        std::iter::from_fn(|| heard.try_recv().ok()).collect()
    }

    #[test]
    fn a_copy_is_sent_once_and_never_one_from_before_the_device_came() {
        let looks = vec![Look::Changed, Look::Changed, Look::Changed, Look::LetGo];
        let said = said(looks, &[Some("old"), Some("old"), Some("new"), Some("new"), Some("new")], |_, _| {});
        assert_eq!(said, [ControlMessage::Clipboard("new".to_owned()), ControlMessage::NothingCopied { heard: 1 }]);
    }

    #[test]
    fn a_copy_that_cant_be_read_is_answered_as_nothing_copied() {
        let said = said(vec![Look::LetGo], &[Some("old"), None], |_, _| {});
        assert_eq!(said, [ControlMessage::NothingCopied { heard: 1 }]);
    }

    #[test]
    fn a_locked_computer_sends_no_copy() {
        let locks = |_: &Mutex<Known>, locked: &AtomicBool| locked.store(true, Ordering::Relaxed);
        assert_eq!(
            said(vec![Look::Changed, Look::LetGo], &[None, Some("new"), Some("new")], locks),
            [ControlMessage::NothingCopied { heard: 1 }]
        );
    }

    #[test]
    fn what_was_read_as_the_device_gave_its_own_copy_isnt_sent() {
        let given = |known: &Mutex<Known>, _: &AtomicBool| lock(known).given += 1;
        assert_eq!(said(vec![Look::Changed], &[None, Some("from before")], given), []);
    }
}
