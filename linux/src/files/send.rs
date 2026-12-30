//! One transfer given: `FileSending`'s rules, for files as they are. A thread reads them ahead; they leave within the
//! credit the other device gives and at the session's pace, and what became of them is what that device says.

use super::pace::{Pace, Schedule};
use super::receive::{Heard, READ_BACK};
use super::walk::{Item, Source, Walk};
use crate::session::MonoClock;
use crate::transport::{next_file, send_file};
use crate::wire::{
    ControlMessage, FileFailure, FileItem, FileMessage, FileOffer, FileOutcome, FilePurpose, FileRefusal, data_header,
};
use sha2::{Digest, Sha256};
use std::fs::OpenOptions;
use std::future::{Future, pending};
use std::io::{self, Cursor};
use std::os::unix::fs::OpenOptionsExt;
use std::pin::{Pin, pin};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex, PoisonError};
use std::time::Duration;
use tokio::io::{AsyncRead, AsyncWrite, AsyncWriteExt};
use tokio::sync::mpsc::{Receiver, Sender, UnboundedSender, channel};
use tokio::task::spawn_blocking;
use tokio::time::{Instant, interval, sleep, timeout};
use tracing::info;

// How long the other device may say nothing while it is waited for, as `FileSending.quietLimit`, and how much slower
// its last word may be for every byte it has to put in place, as a spinning disk does.
const QUIET: Duration = Duration::from_secs(30);
const SLOWEST_DISK: u64 = 100_000_000;
// How often this computer asks the time while it sends, as the viewer does. The pace goes by the answers.
const PROBE_EVERY: Duration = Duration::from_millis(50);
// Pieces read before they are sent: enough that the disk is never waited for between two.
const AHEAD: usize = 4;
// Words heard and not taken yet. The other device says one for each 64 KiB.
const WAITING: usize = 4;

/// Files or a picture copied here, looked through as they will go.
pub struct Offered {
    pub purpose: FilePurpose,
    /// Where it was let go across the picture and down it, and 0 for what wasn't dropped.
    pub at: (u16, u16),
    pub walk: Walk,
}

impl Offered {
    pub fn offer(&self) -> FileOffer {
        let Walk { items, bytes, roots } = &self.walk;
        // Never more than a transfer carries, which a walk sees to.
        let items = items.len() as u32;
        let name = roots.first().cloned().unwrap_or_default();
        FileOffer { purpose: self.purpose, x: self.at.0, y: self.at.1, items, bytes: *bytes, name }
    }
}

/// How a transfer given ended.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum End {
    /// Where, and the name of the first of it there.
    Landed(FileOutcome, String),
    Refused(FileRefusal),
    /// Here or there.
    Failed(FileFailure),
    /// The stream ended, or the other device said nothing for too long.
    Cut,
    /// All of it went, and the other device never said what became of it.
    Unanswered,
    /// No stream opened in time.
    NotOpened,
    /// A drop for a display that isn't shown any more.
    DisplayChanged,
    /// A drop whose computer was only watched again before it could go.
    NotControlled,
}

/// The pace of one session's files, kept between its transfers.
pub struct Pacing {
    pace: Mutex<Pace>,
    clock: MonoClock,
    // Asks the time while files go; none where the session asks all along.
    say: Option<UnboundedSender<ControlMessage>>,
}

impl Pacing {
    pub fn new(clock: MonoClock, say: Option<UnboundedSender<ControlMessage>>) -> Self {
        Self { pace: Mutex::new(Pace::new()), clock, say }
    }

    /// The other device answered a probe `sent` then: the time it held it is its own, and doesn't count.
    pub fn heard(&self, sent: u64, received: u64, replied: u64) {
        let now = self.clock.now_ns();
        let trip = now.saturating_sub(sent).saturating_sub(replied.saturating_sub(received));
        self.with(|pace| pace.heard(trip, now));
    }

    fn with<Value>(&self, body: impl FnOnce(&mut Pace) -> Value) -> Value {
        body(&mut self.pace.lock().unwrap_or_else(PoisonError::into_inner))
    }

    async fn probe(&self) {
        let Some(say) = &self.say else { return pending().await };
        let mut ticks = interval(PROBE_EVERY);
        for id in 0.. {
            ticks.tick().await;
            let _ = say.send(ControlMessage::ClockProbe { id, sent: self.clock.now_ns() });
        }
    }
}

/// Sends what was offered, until it is over or `stopped`, which the other device is told as a cancel. One `is_resumed`
/// isn't offered again: the other device says how much of it it holds. The bytes of files that went so far are counted
/// in `gone`, and `answered` hears that the offer was.
pub async fn send(
    offered: &Arc<Offered>,
    is_resumed: bool,
    pacing: &Arc<Pacing>,
    gone: &AtomicU64,
    answered: impl FnOnce(),
    stopped: impl Future<Output = ()>,
    say: &mut (impl AsyncWrite + Unpin),
    hear: &mut (impl AsyncRead + Unpin),
) -> End {
    let (tell, heard) = channel(WAITING);
    // Given up in the middle of a message it would lose its place, so it reads to the end beside the sending.
    let listening = async move {
        while let Some(word) = next_file(hear).await {
            if tell.send(word).await.is_err() {
                break;
            }
        }
        drop(tell);
        pending().await
    };
    let began = Instant::now();
    let cuts = pacing.with(|pace| pace.cuts());
    let mut sending =
        Sending { say, heard, pacing, gone, stopped: pin!(stopped), schedule: Schedule::default(), began, unread: 0 };
    let end = tokio::select! {
        end = sending.run(offered, is_resumed, answered) => end.unwrap_or_else(|end| end),
        end = listening => end,
        () = pacing.probe() => End::Cut,
    };
    let (rate, cuts) = pacing.with(|pace| (pace.rate(), pace.cuts() - cuts));
    let (bytes, seconds) = (offered.walk.bytes, began.elapsed().as_secs_f32());
    // Never what the files are called.
    let ended = if let End::Landed(outcome, _) = &end { format!("{outcome:?}") } else { format!("{end:?}") };
    info!("A copy of {bytes} bytes ended after {seconds:.1} s: {ended}, at {rate:.0} bytes a second, cut {cuts} times");
    end
}

struct Sending<'a, Say, Stopped> {
    say: &'a mut Say,
    heard: Receiver<Heard>,
    pacing: &'a Arc<Pacing>,
    gone: &'a AtomicU64,
    // Not asked again once it says so.
    stopped: Pin<&'a mut Stopped>,
    schedule: Schedule,
    began: Instant,
    // Sent, and not given back as credit.
    unread: usize,
}

impl<Say: AsyncWrite + Unpin, Stopped: Future<Output = ()>> Sending<'_, Say, Stopped> {
    async fn run(
        &mut self,
        offered: &Arc<Offered>,
        is_resumed: bool,
        answered: impl FnOnce(),
    ) -> Result<End, End> {
        // Reading back what it holds, or putting it in place, takes the other device longer the more it is.
        let slow = QUIET + Duration::from_secs(offered.walk.bytes / SLOWEST_DISK);
        if !is_resumed {
            send_file(self.say, &FileMessage::Offer(offered.offer())).await.map_err(|_| End::Cut)?;
        }
        let answer = self.answer(if is_resumed { slow } else { QUIET }).await;
        answered();
        let start = match answer? {
            FileMessage::Accept if !is_resumed => None,
            FileMessage::Refuse(refusal) if !is_resumed => return Err(End::Refused(refusal)),
            FileMessage::Held { item, offset, digest } if is_resumed && offered.walk.has(item, offset) => {
                Some(Start { item: item as usize, offset, digest })
            }
            _ => return Err(self.fail(FileFailure::BadEntry).await),
        };
        let mut is_looking = start.is_some();
        let (hand, mut made) = channel(AHEAD);
        let (reads, pacing) = (offered.clone(), self.pacing.clone());
        spawn_blocking(move || read(&reads.walk, start, || pacing.with(|pace| pace.piece()), &hand));
        loop {
            let next = tokio::select! {
                biased;
                () = &mut self.stopped => None,
                // It may give up while what it holds is read here.
                word = self.heard.recv(), if is_looking => match said(word) {
                    Ok(_) => return Err(self.fail(FileFailure::BadEntry).await),
                    Err(end) => return Err(end),
                },
                next = made.recv() => Some(next),
            };
            is_looking = false;
            match next {
                None => return Err(self.fail(FileFailure::Cancelled).await),
                Some(None) => break,
                Some(Some(Next::From(offset))) => {
                    send_file(self.say, &FileMessage::From { offset }).await.map_err(|_| End::Cut)?;
                }
                Some(Some(Next::Entry(entry))) => self.put(&entry.encode(), &[]).await?,
                Some(Some(Next::Bytes(bytes))) => {
                    let mut left = &bytes[..];
                    while !left.is_empty() {
                        let (piece, rest) = left.split_at(left.len().min(self.pacing.with(|pace| pace.piece())));
                        self.put(&data_header(piece.len()), piece).await?;
                        self.gone.fetch_add(piece.len() as u64, Ordering::Relaxed);
                        left = rest;
                    }
                }
                Some(Some(Next::Failed)) => return Err(self.fail(FileFailure::CouldntRead).await),
            }
        }
        send_file(self.say, &FileMessage::Done).await.map_err(|_| End::Cut)?;
        let _ = self.say.shutdown().await;
        // Too late to stop it now.
        loop {
            match self.word(slow).await {
                Ok(FileMessage::Landed { outcome, name }) => return Ok(End::Landed(outcome, name)),
                Ok(FileMessage::Credit { .. }) => {}
                Ok(_) => return Err(End::Failed(FileFailure::BadEntry)),
                Err(End::Cut) => return Err(End::Unanswered),
                Err(end) => return Err(end),
            }
        }
    }

    // One message, once there is credit for it, and then the wait the pace asks for.
    async fn put(&mut self, header: &[u8], body: &[u8]) -> Result<(), End> {
        let cost = header.len() + body.len();
        while self.unread + cost > self.pacing.with(|pace| pace.unread()) {
            match self.answer(QUIET).await? {
                FileMessage::Credit { bytes } if bytes as usize <= self.unread => self.unread -= bytes as usize,
                _ => return Err(self.fail(FileFailure::BadEntry).await),
            }
        }
        self.say.write_all(header).await.map_err(|_| End::Cut)?;
        self.say.write_all(body).await.map_err(|_| End::Cut)?;
        self.unread += cost;
        let gap = self.pacing.with(|pace| {
            pace.sent(cost);
            pace.gap(cost)
        });
        let Some(wait) = self.schedule.sent(self.began.elapsed(), gap) else { return Ok(()) };
        tokio::select! {
            biased;
            () = &mut self.stopped => Err(self.fail(FileFailure::Cancelled).await),
            () = sleep(wait) => Ok(()),
        }
    }

    // What the other device says next, unless this is stopped first.
    async fn answer(&mut self, limit: Duration) -> Result<FileMessage, End> {
        let word = tokio::select! {
            biased;
            () = &mut self.stopped => None,
            word = timeout(limit, self.heard.recv()) => Some(word),
        };
        match word {
            Some(word) => said(word.ok().flatten()),
            None => Err(self.fail(FileFailure::Cancelled).await),
        }
    }

    async fn word(&mut self, limit: Duration) -> Result<FileMessage, End> {
        said(timeout(limit, self.heard.recv()).await.ok().flatten())
    }

    async fn fail(&mut self, failure: FileFailure) -> End {
        let _ = send_file(self.say, &FileMessage::Failed(failure)).await;
        End::Failed(failure)
    }
}

fn said(word: Option<Heard>) -> Result<FileMessage, End> {
    match word {
        Some(Heard::Message(FileMessage::Failed(failure))) => Err(End::Failed(failure)),
        Some(Heard::Message(message)) => Ok(message),
        Some(Heard::Garbled) | None => Err(End::Cut),
    }
}

// How much the other device holds of what was cut: the items before one, and so many bytes of that one, with their
// SHA-256.
struct Start {
    item: usize,
    offset: u64,
    digest: [u8; 32],
}

// What the disk gave next.
enum Next {
    // What was cut goes on this far into its file.
    From(u64),
    Entry(FileMessage),
    Bytes(Vec<u8>),
    // A file is gone, can't be read, or is shorter than it was offered.
    Failed,
}

// Reads what goes, in its order and in pieces of the size that goes, as one of another is cut in two uneven ones, for
// as long as it is taken.
fn read(walk: &Walk, start: Option<Start>, size: impl Fn() -> usize, hand: &Sender<Next>) {
    let first = start.as_ref().map_or(0, |start| start.item);
    let mut begun = None;
    if let Some(start) = start {
        let item = walk.items.get(first);
        // Anything but a file of the size it was offered with can't go as it was offered.
        if item.is_some_and(|item| !item.is_as_large()) {
            let _ = hand.blocking_send(Next::Failed);
            return;
        }
        begun = item.and_then(|item| held(item, &start, || hand.is_closed()));
        if hand.blocking_send(Next::From(begun.as_ref().map_or(0, |(_, offset)| *offset))).is_err() {
            return;
        }
    }
    for item in &walk.items[first..] {
        let entry = FileMessage::Entry { path: item.path.clone(), changed: item.changed, item: item.item.clone() };
        if hand.blocking_send(Next::Entry(entry)).is_err() {
            return;
        }
        let (FileItem::File { size: whole, .. }, Some(source)) = (&item.item, &item.source) else { continue };
        let (mut file, offset) = begun.take().map_or((None, 0), |(file, offset)| (Some(file), offset));
        let mut left = *whole - offset;
        while left > 0 {
            let piece = piece(source, &mut file, left.min(size() as u64) as usize);
            left -= piece.as_ref().map_or(0, |bytes| bytes.len() as u64);
            let is_over = piece.is_err();
            let next = piece.map_or_else(
                |error| {
                    info!("A file copied here couldn't be read: {error}");
                    Next::Failed
                },
                Next::Bytes,
            );
            if hand.blocking_send(next).is_err() || is_over {
                return;
            }
        }
    }
}

// A file the other device holds the first bytes of, open just after them, and how many they are: only when it is as it
// was offered and those are its bytes. Any other goes again from its start. Those of a large file take a while, and are
// read only until it `stops`.
fn held(item: &Item, start: &Start, stops: impl Fn() -> bool) -> Option<(Box<dyn io::Read>, u64)> {
    let source = item.source.as_ref().filter(|_| start.offset > 0 && item.is_unchanged())?;
    let mut file = open(source).ok()?;
    let mut digest = Sha256::new();
    let mut piece = vec![0; READ_BACK];
    let mut left = start.offset;
    while left > 0 && !stops() {
        let count = left.min(READ_BACK as u64) as usize;
        file.read_exact(&mut piece[..count]).ok()?;
        digest.update(&piece[..count]);
        left -= count as u64;
    }
    (left == 0 && digest.finalize()[..] == start.digest).then_some((file, start.offset))
}

// Exactly this much more of a file, which is opened with its first piece.
fn piece(source: &Source, file: &mut Option<Box<dyn io::Read>>, size: usize) -> io::Result<Vec<u8>> {
    let file = match file {
        Some(file) => file,
        None => file.insert(open(source)?),
    };
    let mut bytes = vec![0; size];
    file.read_exact(&mut bytes)?;
    Ok(bytes)
}

// Neither followed nor waited for, should there be a link or a pipe by now.
fn open(source: &Source) -> io::Result<Box<dyn io::Read>> {
    let path = match source {
        Source::Memory(bytes) => return Ok(Box::new(Cursor::new(bytes.clone()))),
        Source::Disk(path) => path,
    };
    let file = OpenOptions::new().read(true).custom_flags(libc::O_NOFOLLOW | libc::O_NONBLOCK).open(path)?;
    if file.metadata()?.is_file() { Ok(Box::new(file)) } else { Err(io::ErrorKind::InvalidInput.into()) }
}

#[cfg(test)]
mod tests {
    use super::super::store::tests::Saved;
    use super::*;
    use crate::wire::FILE_CREDIT_WINDOW;
    use rustix::fs::{CWD, Mode, mkfifoat};
    use std::fs;
    use std::os::unix::fs::symlink;
    use std::path::Path;
    use tokio::io::{DuplexStream, duplex, split};
    use tokio::sync::{mpsc, oneshot};
    use tokio::task::JoinHandle;

    // A folder of a small file, an empty one and one of `size` bytes, copied.
    fn copied(saved: &Saved, size: usize) -> Arc<Offered> {
        let work = saved.0.join("Work");
        fs::create_dir(&work).unwrap();
        fs::write(work.join("a"), "hello").unwrap();
        fs::write(work.join("b"), "").unwrap();
        fs::write(work.join("c"), vec![7; size]).unwrap();
        let walk = Walk::new(&[work], || false).unwrap();
        Arc::new(Offered { purpose: FilePurpose::PastedFiles, at: (0, 0), walk })
    }

    fn sending(offered: Arc<Offered>) -> (DuplexStream, oneshot::Sender<()>, JoinHandle<End>) {
        going(offered, false)
    }

    // Sends it to the stream given back, which holds more than a transfer may have on its way.
    fn going(offered: Arc<Offered>, is_resumed: bool) -> (DuplexStream, oneshot::Sender<()>, JoinHandle<End>) {
        let (there, here) = duplex(FILE_CREDIT_WINDOW * 4);
        let (stop, stopped) = oneshot::channel::<()>();
        let sent = tokio::spawn(async move {
            let (say, _said) = mpsc::unbounded_channel();
            let pacing = Arc::new(Pacing::new(MonoClock::new(), Some(say)));
            let (mut hear, mut say) = split(here);
            // One dropped stops nothing.
            let stopped = async {
                if stopped.await.is_err() {
                    pending().await
                }
            };
            send(&offered, is_resumed, &pacing, &AtomicU64::new(0), || (), stopped, &mut say, &mut hear).await
        });
        (there, stop, sent)
    }

    async fn heard(stream: &mut DuplexStream) -> FileMessage {
        let Some(Heard::Message(message)) = next_file(stream).await else { panic!("the stream ended") };
        message
    }

    #[tokio::test]
    async fn a_copy_goes_whole_and_in_order() {
        let saved = Saved::new();
        let (mut there, _stop, sent) = sending(copied(&saved, 70_000));
        let FileMessage::Offer(offer) = heard(&mut there).await else { panic!("nothing was offered") };
        assert_eq!((offer.items, offer.bytes, offer.name.as_str()), (4, 70_005, "Work"));
        send_file(&mut there, &FileMessage::Accept).await.unwrap();
        let (mut paths, mut bytes) = (Vec::new(), Vec::new());
        loop {
            match heard(&mut there).await {
                FileMessage::Entry { path, .. } => paths.push(path.join("/")),
                FileMessage::Data(more) => bytes.extend(more),
                message => break assert_eq!(message, FileMessage::Done),
            }
        }
        assert_eq!(paths, ["Work", "Work/a", "Work/b", "Work/c"]);
        assert!(bytes[..5] == *b"hello" && bytes[5..] == [7; 70_000]);
        let landed = FileMessage::Landed { outcome: FileOutcome::OnClipboard, name: "Work".to_owned() };
        send_file(&mut there, &landed).await.unwrap();
        assert_eq!(sent.await.unwrap(), End::Landed(FileOutcome::OnClipboard, "Work".to_owned()));
    }

    #[test]
    fn a_file_is_read_in_pieces_of_the_size_that_goes() {
        let saved = Saved::new();
        let offered = copied(&saved, 1_000);
        let (hand, mut made) = channel(100);
        let sizes = std::cell::Cell::new(100);
        // As the pace rises.
        read(&offered.walk, None, || sizes.replace(400), &hand);
        drop(hand);
        let mut read = Vec::new();
        while let Some(next) = made.blocking_recv() {
            if let Next::Bytes(bytes) = next {
                read.push(bytes.len());
            }
        }
        assert_eq!(read, [5, 400, 400, 200]);
    }

    #[tokio::test]
    async fn a_copy_that_was_cut_goes_on_only_after_bytes_that_are_still_its_own() {
        let saved = Saved::new();
        let offered = copied(&saved, 9);
        let sha = |bytes: &[u8]| Sha256::digest(bytes).into();
        for (item, offset, digest, from, left) in [
            (3, 4, sha(&[7; 4]), 4, 5),
            (3, 4, sha(&[8; 4]), 0, 9),
            (3, 0, sha(&[]), 0, 9),
            (1, 2, sha(b"he"), 2, 3 + 9),
            // Only the word that it is whole is missing.
            (4, 0, sha(&[]), 0, 0),
        ] {
            let (mut there, _stop, sent) = going(offered.clone(), true);
            send_file(&mut there, &FileMessage::Held { item, offset, digest }).await.unwrap();
            assert_eq!(heard(&mut there).await, FileMessage::From { offset: from });
            let (mut entries, mut bytes) = (0, 0);
            loop {
                match heard(&mut there).await {
                    FileMessage::Entry { .. } => entries += 1,
                    FileMessage::Data(more) => bytes += more.len(),
                    message => break assert_eq!(message, FileMessage::Done),
                }
            }
            assert_eq!((entries, bytes), (4 - item, left));
            drop(there);
            assert_eq!(sent.await.unwrap(), End::Unanswered);
        }
        // Of the same size and beginning, and changed since.
        fs::write(saved.0.join("Work/c"), [7, 7, 7, 7, 8, 8, 8, 8, 8]).unwrap();
        let changed = std::time::UNIX_EPOCH + Duration::from_secs(5);
        fs::File::options().write(true).open(saved.0.join("Work/c")).unwrap().set_modified(changed).unwrap();
        let (mut there, _stop, _sent) = going(offered.clone(), true);
        send_file(&mut there, &FileMessage::Held { item: 3, offset: 4, digest: sha(&[7; 4]) }).await.unwrap();
        assert_eq!(heard(&mut there).await, FileMessage::From { offset: 0 });
        // One that grew would land cut short.
        for size in [20, 5] {
            fs::write(saved.0.join("Work/c"), vec![7; size]).unwrap();
            for offset in [0, 4] {
                let (mut there, _stop, sent) = going(offered.clone(), true);
                let digest = sha(&[7; 4][..offset as usize]);
                send_file(&mut there, &FileMessage::Held { item: 3, offset, digest }).await.unwrap();
                assert_eq!(heard(&mut there).await, FileMessage::Failed(FileFailure::CouldntRead));
                assert_eq!(sent.await.unwrap(), End::Failed(FileFailure::CouldntRead));
            }
        }
        // A place there is none of in it.
        for (item, offset) in [(5, 0), (0, 1), (3, 9), (4, 1)] {
            let (mut there, _stop, sent) = going(offered.clone(), true);
            send_file(&mut there, &FileMessage::Held { item, offset, digest: sha(&[]) }).await.unwrap();
            assert_eq!(heard(&mut there).await, FileMessage::Failed(FileFailure::BadEntry));
            assert_eq!(sent.await.unwrap(), End::Failed(FileFailure::BadEntry));
        }
    }

    #[tokio::test]
    async fn no_more_goes_than_there_is_credit_for() {
        let saved = Saved::new();
        let (mut there, stop, sent) = sending(copied(&saved, 1 << 20));
        heard(&mut there).await;
        send_file(&mut there, &FileMessage::Accept).await.unwrap();
        let mut unread = 0;
        // By the real clock, as a thread reads the file: long enough for one on a busy computer.
        while let Ok(message) = timeout(Duration::from_millis(500), heard(&mut there)).await {
            unread += message.cost();
        }
        // As much as its pace lets lie there, before any answer to a probe.
        assert!((64 * 1024..=131_072).contains(&unread), "{unread}");
        // It goes on with more credit, and stops while it waits for the next.
        send_file(&mut there, &FileMessage::Credit { bytes: 64 * 1024 }).await.unwrap();
        assert!(matches!(heard(&mut there).await, FileMessage::Data(_)));
        stop.send(()).unwrap();
        while let FileMessage::Data(_) = heard(&mut there).await {}
        assert_eq!(sent.await.unwrap(), End::Failed(FileFailure::Cancelled));
    }

    #[tokio::test]
    async fn a_file_that_changed_since_it_was_offered_fails_the_transfer() {
        let changes: [fn(&Path) -> io::Result<()>; 4] = [
            |file| fs::remove_file(file),
            |file| fs::write(file, "less"),
            // As long as the file was, and not what was offered.
            |file| {
                fs::rename(file, file.with_extension("moved"))?;
                symlink(file.with_extension("moved"), file)
            },
            // Waited for, it would never open.
            |file| {
                fs::remove_file(file)?;
                Ok(mkfifoat(CWD, file, Mode::RUSR)?)
            },
        ];
        for change in changes {
            let saved = Saved::new();
            let offered = copied(&saved, 5);
            change(&saved.0.join("Work/c")).unwrap();
            let (mut there, _stop, sent) = sending(offered);
            heard(&mut there).await;
            send_file(&mut there, &FileMessage::Accept).await.unwrap();
            let last = loop {
                match heard(&mut there).await {
                    FileMessage::Entry { .. } | FileMessage::Data(_) => {}
                    message => break message,
                }
            };
            assert_eq!(last, FileMessage::Failed(FileFailure::CouldntRead));
            assert_eq!(sent.await.unwrap(), End::Failed(FileFailure::CouldntRead));
        }
    }

    #[tokio::test]
    async fn what_the_other_device_answers_ends_it() {
        let saved = Saved::new();
        let offered = copied(&saved, 5);
        for (answer, end) in [
            (FileMessage::Refuse(FileRefusal::NoRoom), End::Refused(FileRefusal::NoRoom)),
            (FileMessage::Failed(FileFailure::Cancelled), End::Failed(FileFailure::Cancelled)),
            (FileMessage::Done, End::Failed(FileFailure::BadEntry)),
        ] {
            let (mut there, _stop, sent) = sending(offered.clone());
            heard(&mut there).await;
            send_file(&mut there, &answer).await.unwrap();
            assert_eq!(sent.await.unwrap(), end);
        }
        let (there, _stop, sent) = sending(offered);
        drop(there);
        assert_eq!(sent.await.unwrap(), End::Cut);
    }
}
