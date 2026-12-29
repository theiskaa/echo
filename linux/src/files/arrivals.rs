//! The streams a viewer opens for files, on the computer it uses: `FileDoor` and `Arrivals`. Files sent to be kept, or
//! dropped on the picture, are saved in Downloads/Echo, one transfer at a time. Nothing else is taken from a viewer or
//! given to one yet, and whoever asks is told so: a stream only cut off would read as a lost connection there.

use super::places::saved_folder;
use super::receive::{Arrival, Heard, Receiving, landed};
use super::store::{Store, room};
use crate::host::{End, Host};
use crate::identity::KeyHash;
use crate::transport::{next_file, send_file};
use crate::wire::{FileFailure, FileMessage, FileOffer, FilePurpose, FileRefusal, Lane};
use quinn::Connection;
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::pin::pin;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::Duration;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};
use tokio::sync::{mpsc, watch};
use tokio::task::{JoinSet, spawn_blocking};
use tokio::time::{Instant, timeout};
use tracing::info;

// How long a new stream has to say what it is, as `FileDoor.firstWord`.
const FIRST_WORD: Duration = Duration::from_secs(5);
// How long the other device has to end its side once a transfer is over, as a Mac gives it.
const LAST_READ: Duration = Duration::from_secs(10);
// How long what came of a transfer is kept for a device that lost its link, as `ComeBack.within`: a viewer tries to
// come back for 120 s, after 5 s of silence.
const KEPT: Duration = Duration::from_secs(125);
// How long a transfer taken up waits for the one before it to end, as `HeldTransfers.settling`.
const SETTLING: Duration = Duration::from_secs(120);
// The room a transfer leaves on the disk, as `Room.spare`.
const SPARE: u64 = 1_000_000_000;
// Messages read but not taken yet. The credit bounds their bytes; this only lets the next be read while one is written.
const WAITING: usize = 4;

/// What is kept of each device's last transfer, for it to ask about or take up after its link was cut.
pub type Held = HashMap<KeyHash, Kept>;

pub struct Kept {
    offer: FileOffer,
    what: What,
    at: Instant,
}

enum What {
    // How it ended.
    Word(FileMessage),
    // What came of it.
    Part(Receiving),
}

/// One session's files.
#[derive(Clone)]
pub struct Arrivals {
    pub host: Arc<Host>,
    pub viewer: KeyHash,
    pub name: String,
    /// Where Downloads/Echo is, when there is a place for it.
    pub echo: Option<PathBuf>,
    pub locked: Arc<AtomicBool>,
    pub ended: watch::Receiver<End>,
}

impl Arrivals {
    /// Answers each stream until the connection closes, and returns once nothing is being written any more: a transfer
    /// is told by its stream's end, never dropped in the middle of one.
    pub async fn serve(self, connection: Connection) {
        let mut streams = JoinSet::new();
        while let Ok((say, hear)) = connection.accept_bi().await {
            while streams.try_join_next().is_some() {}
            let arrivals = self.clone();
            streams.spawn(async move { arrivals.answer(say, hear).await });
        }
        while streams.join_next().await.is_some() {}
        self.give_up().await;
    }

    // Nothing is held for a device the person here turned away. It waits for what the session before may still be
    // putting down. How a transfer ended is still told, or the device would send again what is saved.
    async fn give_up(&self) {
        if !self.host.turned_away(self.viewer) {
            return;
        }
        let mut held = self.host.files.lock().await;
        let part = held.remove(&self.viewer);
        if let Some(Kept { what: What::Part(_), .. }) = part {
            drop(spawn_blocking(move || drop(part)));
        } else {
            held.extend(part.map(|word| (self.viewer, word)));
        }
    }

    async fn answer(&self, mut say: impl AsyncWrite + Unpin, mut hear: impl AsyncRead + Unpin) {
        let Ok(Some(first)) = timeout(FIRST_WORD, first(&mut hear)).await else { return };
        let word = match first {
            FileMessage::Offer(offer) if matches!(offer.purpose, FilePurpose::Kept | FilePurpose::Dropped) => {
                self.keep(offer, &mut say, &mut hear).await
            }
            // What is dragged out of the picture goes only from the computer it shows.
            FileMessage::Offer(offer) if offer.purpose == FilePurpose::Dragged => {
                Some(FileMessage::Failed(FileFailure::BadEntry))
            }
            FileMessage::Offer(_) => Some(FileMessage::Refuse(FileRefusal::CantUseFolder)),
            FileMessage::Resume(offer) => self.resume(offer, &mut say, &mut hear).await,
            FileMessage::Fetch { .. } => Some(FileMessage::Refuse(FileRefusal::Gone)),
            _ => return,
        };
        if let Some(word) = word {
            let _ = send_file(&mut say, &word).await;
        }
        let _ = say.shutdown().await;
        // What follows is read and left, as cutting the stream off could overtake the last word.
        let _ = timeout(LAST_READ, tokio::io::copy(&mut hear, &mut tokio::io::sink())).await;
    }

    // Files to save, from their offer to their end: what is still to be said of them.
    async fn keep(
        &self,
        offer: FileOffer,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        // Held to the end: it is one transfer at a time, whichever connection it is on.
        let mut held = self.host.files.lock().await;
        // What an ending session is offered changes nothing for the next.
        if *self.ended.borrow() != End::No {
            return refused(FileRefusal::NotAllowed);
        }
        let before = held.remove(&self.viewer);
        let is_locked = self.locked.load(Ordering::Relaxed);
        let echo = self.echo.clone();
        let (bytes, items) = (offer.bytes, offer.items);
        let placed = spawn_blocking(move || {
            // What the device gives up by sending something new makes room for it.
            drop(before);
            if is_locked {
                return Err(FileRefusal::Locked);
            }
            place(&echo.ok_or(FileRefusal::CantUseFolder)?, bytes)
        });
        let store = match placed.await.unwrap_or(Err(FileRefusal::CantUseFolder)) {
            Ok(store) => store,
            Err(refusal) => return refused(refusal),
        };
        info!("A transfer began: {items} items, {bytes} bytes");
        let _ = send_file(say, &FileMessage::Accept).await;
        self.run(&mut held, offer.clone(), Receiving::new(offer, store), false, say, hear).await;
        None
    }

    // A transfer whose stream was cut: its last word again, or it goes on from what came of it.
    async fn resume(
        &self,
        offer: FileOffer,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        // The one it means may still be arriving on the connection before, or being saved. It isn't called gone then:
        // the device would send it again, and it would be here twice.
        let mut held = timeout(SETTLING, self.host.files.lock()).await.ok()?;
        // Left as it is for the next session.
        if *self.ended.borrow() != End::No {
            return None;
        }
        let kept = match held.remove(&self.viewer) {
            Some(kept) if kept.offer == offer && kept.at.elapsed() < KEPT => kept,
            other => {
                held.extend(other.map(|other| (self.viewer, other)));
                return refused(FileRefusal::Gone);
            }
        };
        let part = match kept.what {
            What::Word(ref word) => {
                let word = word.clone();
                held.insert(self.viewer, kept);
                return Some(word);
            }
            What::Part(part) => part,
        };
        let is_locked = self.locked.load(Ordering::Relaxed);
        // A part refused is over, and goes.
        let judged = spawn_blocking(move || match part.room() {
            _ if is_locked => Err(FileRefusal::Locked),
            Ok((room, coming)) if fits(coming, room) => Ok(part),
            Ok(_) => Err(FileRefusal::NoRoom),
            Err(_) => Err(FileRefusal::Gone),
        });
        match judged.await.unwrap_or(Err(FileRefusal::Gone)) {
            Ok(part) => self.run(&mut held, offer, part, true, say, hear).await,
            Err(refusal) => return refused(refusal),
        }
        None
    }

    // Runs a transfer to its end, and keeps what came of it for the device to come back to.
    async fn run(
        &self,
        held: &mut Held,
        offer: FileOffer,
        part: Receiving,
        is_resumed: bool,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) {
        let began = Instant::now();
        let (arrival, part) = run(part, is_resumed, say, hear).await;
        let what = match (arrival, part) {
            (Arrival::Saved { name, count }, _) => {
                info!("A transfer was saved: {count} items at the top, {:.1} s", began.elapsed().as_secs_f32());
                self.host.landed(&self.name, &name, count);
                What::Word(landed(offer.purpose, name))
            }
            (Arrival::Failed(failure), _) => {
                info!("A transfer ended before it arrived: {failure:?}");
                What::Word(FileMessage::Failed(failure))
            }
            (Arrival::Cut, part) => {
                info!("A transfer was cut short");
                let Some(part) = part else { return };
                What::Part(part)
            }
        };
        held.insert(self.viewer, Kept { offer, what, at: Instant::now() });
        // Removed once its time is up and no transfer is under way.
        let host = Arc::downgrade(&self.host);
        tokio::spawn(async move {
            tokio::time::sleep(KEPT).await;
            if let Some(host) = host.upgrade() {
                let mut held = host.files.lock().await;
                let old: Held = held.extract_if(|_, kept| kept.at.elapsed() >= KEPT).collect();
                drop(spawn_blocking(move || drop(old)));
            }
        });
    }
}

fn refused(refusal: FileRefusal) -> Option<FileMessage> {
    info!("A transfer was refused: {refusal:?}");
    Some(FileMessage::Refuse(refusal))
}

// The folder a transfer arrives in, in the one it is saved in, once there is room for it.
fn place(echo: &Path, bytes: u64) -> Result<Store, FileRefusal> {
    let cant = |error| {
        info!("Downloads/Echo can't be used: {error}");
        FileRefusal::CantUseFolder
    };
    let saved = saved_folder(echo).map_err(cant)?;
    if !fits(bytes, room(&saved).map_err(cant)?) {
        return Err(FileRefusal::NoRoom);
    }
    Store::new(saved).map_err(cant)
}

fn fits(bytes: u64, room: u64) -> bool {
    room.checked_sub(SPARE).is_some_and(|room| room > bytes)
}

// What a stream begins with: nothing for one that isn't a file's.
async fn first(hear: &mut (impl AsyncRead + Unpin)) -> Option<FileMessage> {
    let mut lane = [0u8];
    hear.read_exact(&mut lane).await.ok()?;
    match next_file(hear).await {
        Some(Heard::Message(message)) if lane[0] == Lane::File as u8 => Some(message),
        _ => None,
    }
}

// One transfer: read here, taken in on a thread of its own, and answered here. Each read is let run to its end, as one
// given up in the middle of a message would lose its place. What came of one that was cut is given back.
async fn run(
    mut part: Receiving,
    is_resumed: bool,
    say: &mut (impl AsyncWrite + Unpin),
    hear: &mut (impl AsyncRead + Unpin),
) -> (Arrival, Option<Receiving>) {
    let (hand, heard) = mpsc::channel(WAITING);
    let (tell, mut told) = mpsc::unbounded_channel();
    let taking = spawn_blocking(move || {
        let arrival = part.run(is_resumed, heard, &tell);
        let part = (arrival == Arrival::Cut).then_some(part);
        (arrival, part)
    });
    let mut reading = pin!(async move {
        while let Some(next) = next_file(hear).await {
            if hand.send(next).await.is_err() {
                break;
            }
        }
    });
    let mut is_read = false;
    loop {
        tokio::select! {
            word = told.recv() => match word {
                Some(word) => {
                    let _ = send_file(say, &word).await;
                }
                None => break,
            },
            () = &mut reading, if !is_read => is_read = true,
        }
    }
    taking.await.unwrap_or((Arrival::Failed(FileFailure::CouldntWrite), None))
}

#[cfg(test)]
mod tests {
    use super::super::store::tests::Saved;
    use super::*;
    use crate::wire::{FileItem, FileOutcome};
    use tokio::io::DuplexStream;
    use tokio::task::JoinHandle;

    fn offer(purpose: FilePurpose, bytes: u64) -> FileOffer {
        FileOffer { purpose, x: 0, y: 0, items: 1, bytes, name: "a".to_owned() }
    }

    fn file(size: u64) -> FileMessage {
        FileMessage::Entry { path: vec!["a".to_owned()], changed: 0, item: FileItem::File { size, runs: false } }
    }

    // A session whose files are saved in a folder of the test's, and what ends it.
    fn session(saved: &Saved) -> (Arrivals, watch::Sender<End>) {
        let (end, ended) = watch::channel(End::No);
        let host = Host::new("Studio".to_owned(), KeyHash([1; 32]), 7, saved.0.join("allowed.json"));
        let (locked, echo) = (Arc::default(), Some(saved.0.join("Echo")));
        (Arrivals { host, viewer: KeyHash([5; 32]), name: "Ipad".to_owned(), echo, locked, ended }, end)
    }

    // A stream opened with these, in memory.
    async fn open(arrivals: &Arrivals, messages: &[FileMessage]) -> (DuplexStream, JoinHandle<()>) {
        let (mut ours, theirs) = tokio::io::duplex(1 << 20);
        let (hear, say) = tokio::io::split(theirs);
        let arrivals = arrivals.clone();
        let answering = tokio::spawn(async move { arrivals.answer(say, hear).await });
        ours.write_all(&[Lane::File as u8]).await.unwrap();
        for message in messages {
            send_file(&mut ours, message).await.unwrap();
        }
        (ours, answering)
    }

    async fn said(stream: &mut DuplexStream) -> Option<FileMessage> {
        match next_file(stream).await {
            Some(Heard::Message(message)) => Some(message),
            _ => None,
        }
    }

    async fn asked(arrivals: &Arrivals, message: FileMessage) -> Option<FileMessage> {
        said(&mut open(arrivals, &[message]).await.0).await
    }

    #[test]
    fn a_transfer_leaves_a_gigabyte_of_room() {
        assert!(fits(5, SPARE + 6));
        assert!(!fits(5, SPARE + 5));
        assert!(!fits(0, SPARE - 1));
        assert!(!fits(u64::MAX, u64::MAX));
    }

    #[tokio::test]
    async fn nothing_is_taken_by_a_locked_computer_or_an_ending_session() {
        let saved = Saved::new();
        let (arrivals, end) = session(&saved);
        let kept = || FileMessage::Offer(offer(FilePurpose::Kept, 0));
        arrivals.locked.store(true, Ordering::Relaxed);
        assert_eq!(asked(&arrivals, kept()).await, Some(FileMessage::Refuse(FileRefusal::Locked)));
        arrivals.locked.store(false, Ordering::Relaxed);
        assert_eq!(asked(&arrivals, kept()).await, Some(FileMessage::Accept));
        end.send(End::Goodbye).unwrap();
        assert_eq!(asked(&arrivals, kept()).await, Some(FileMessage::Refuse(FileRefusal::NotAllowed)));
    }

    #[tokio::test]
    async fn what_isnt_taken_yet_is_said_no_to() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let gone = FileMessage::Refuse(FileRefusal::Gone);
        for (first, answer) in [
            (FileMessage::Offer(offer(FilePurpose::PastedPicture, 0)), FileMessage::Refuse(FileRefusal::CantUseFolder)),
            (FileMessage::Offer(offer(FilePurpose::Dragged, 0)), FileMessage::Failed(FileFailure::BadEntry)),
            (FileMessage::Fetch { id: 1 }, gone.clone()),
            (FileMessage::Resume(offer(FilePurpose::Kept, 0)), gone),
        ] {
            assert_eq!(asked(&arrivals, first).await, Some(answer));
        }
        assert_eq!(asked(&arrivals, FileMessage::Done).await, None);
    }

    #[tokio::test]
    async fn files_dropped_are_saved_too_and_said_to_be_dropped() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let dropped = FileMessage::Offer(offer(FilePurpose::Dropped, 0));
        let (mut stream, _) = open(&arrivals, &[dropped, file(0), FileMessage::Done]).await;
        assert_eq!(said(&mut stream).await, Some(FileMessage::Accept));
        let landed = FileMessage::Landed { outcome: FileOutcome::Dropped, name: "a".to_owned() };
        assert_eq!(said(&mut stream).await, Some(landed.clone()));
        assert!(saved.0.join("Echo/a").exists());
        drop(stream);
        assert_eq!(asked(&arrivals, FileMessage::Resume(offer(FilePurpose::Dropped, 0))).await, Some(landed));
    }

    #[tokio::test]
    async fn a_device_cut_off_before_the_last_word_is_told_it_on_the_next_connection() {
        let saved = Saved::new();
        let (mut arrivals, _end) = session(&saved);
        let kept = offer(FilePurpose::Kept, 0);
        let (stream, answering) =
            open(&arrivals, &[FileMessage::Offer(kept.clone()), file(0), FileMessage::Done]).await;
        drop(stream);
        answering.await.unwrap();
        let landed = FileMessage::Landed { outcome: FileOutcome::Saved, name: "a".to_owned() };
        assert_eq!(asked(&arrivals, FileMessage::Resume(kept.clone())).await, Some(landed));
        let gone = Some(FileMessage::Refuse(FileRefusal::Gone));
        assert_eq!(asked(&arrivals, FileMessage::Resume(offer(FilePurpose::Kept, 1))).await, gone);
        arrivals.viewer = KeyHash([6; 32]);
        assert_eq!(asked(&arrivals, FileMessage::Resume(kept)).await, gone);
    }

    // A transfer of five bytes cut after two.
    async fn cut(arrivals: &Arrivals) {
        let sent = [FileMessage::Offer(offer(FilePurpose::Kept, 5)), file(5), FileMessage::Data(b"he".to_vec())];
        let (stream, answering) = open(arrivals, &sent).await;
        drop(stream);
        answering.await.unwrap();
    }

    #[tokio::test]
    async fn a_transfer_cut_goes_on_when_the_device_comes_back() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        cut(&arrivals).await;
        let (mut stream, _) = open(&arrivals, &[FileMessage::Resume(offer(FilePurpose::Kept, 5))]).await;
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Held { item: 0, offset: 2, .. })));
        for message in
            [FileMessage::From { offset: 2 }, file(5), FileMessage::Data(b"llo".to_vec()), FileMessage::Done]
        {
            send_file(&mut stream, &message).await.unwrap();
        }
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Landed { .. })));
        assert_eq!(std::fs::read(saved.0.join("Echo/a")).unwrap(), b"hello");
    }

    fn resume() -> FileMessage {
        FileMessage::Resume(offer(FilePurpose::Kept, 5))
    }

    const GONE: Option<FileMessage> = Some(FileMessage::Refuse(FileRefusal::Gone));

    #[tokio::test]
    async fn what_was_cut_is_given_up_for_a_new_transfer_or_a_lock() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        // Even for a new one that is refused.
        for given_up_for in [FileMessage::Offer(offer(FilePurpose::Kept, 1)), resume()] {
            cut(&arrivals).await;
            arrivals.locked.store(true, Ordering::Relaxed);
            assert_eq!(asked(&arrivals, given_up_for).await, Some(FileMessage::Refuse(FileRefusal::Locked)));
            arrivals.locked.store(false, Ordering::Relaxed);
            assert_eq!(asked(&arrivals, resume()).await, GONE);
        }
    }

    #[tokio::test]
    async fn nothing_is_held_for_a_device_turned_away() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        arrivals.host.allow(arrivals.viewer, "Ipad", crate::wire::ViewerKind::IPad).unwrap();
        cut(&arrivals).await;
        arrivals.give_up().await;
        assert_eq!(arrivals.host.files.lock().await.len(), 1);
        std::fs::remove_file(saved.0.join("allowed.json")).unwrap();
        arrivals.give_up().await;
        assert_eq!(arrivals.host.files.lock().await.len(), 0);

        // What is saved is still told of.
        let kept = offer(FilePurpose::Kept, 0);
        let sent = [FileMessage::Offer(kept.clone()), file(0), FileMessage::Done];
        let (stream, answering) = open(&arrivals, &sent).await;
        drop(stream);
        answering.await.unwrap();
        arrivals.give_up().await;
        assert!(matches!(asked(&arrivals, FileMessage::Resume(kept)).await, Some(FileMessage::Landed { .. })));
    }

    #[tokio::test]
    async fn a_device_that_comes_back_waits_for_what_is_still_under_way() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let (mut before, _) = open(&arrivals, &[FileMessage::Offer(offer(FilePurpose::Kept, 5)), file(5)]).await;
        assert_eq!(said(&mut before).await, Some(FileMessage::Accept));
        let (mut next, _) = open(&arrivals, &[resume()]).await;
        assert!(timeout(Duration::from_millis(20), said(&mut next)).await.is_err());
        drop(before);
        assert!(matches!(said(&mut next).await, Some(FileMessage::Held { .. })));
    }

    // Told that it was gone, the device would send it all again, and it would be here twice.
    #[tokio::test(start_paused = true)]
    async fn what_is_under_way_for_too_long_is_never_called_gone() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let _under_way = arrivals.host.files.lock().await;
        assert_eq!(asked(&arrivals, resume()).await, None);
    }

    #[tokio::test(start_paused = true)]
    async fn what_was_cut_is_held_for_two_minutes() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        cut(&arrivals).await;
        // Its removal waits, as while another device's transfer is under way.
        let under_way = arrivals.host.files.lock().await;
        tokio::time::sleep(KEPT).await;
        drop(under_way);
        assert_eq!(asked(&arrivals, resume()).await, GONE);
    }

    #[tokio::test]
    async fn an_ending_session_leaves_what_was_cut_for_the_next() {
        let saved = Saved::new();
        let (arrivals, end) = session(&saved);
        cut(&arrivals).await;
        end.send(End::HandOver).unwrap();
        let new = FileMessage::Offer(offer(FilePurpose::Kept, 1));
        assert_eq!(asked(&arrivals, new).await, Some(FileMessage::Refuse(FileRefusal::NotAllowed)));
        assert_eq!(asked(&arrivals, resume()).await, None);
        let next = Arrivals { ended: watch::channel(End::No).1, ..arrivals };
        assert!(matches!(asked(&next, resume()).await, Some(FileMessage::Held { .. })));
    }

    #[tokio::test(start_paused = true)]
    async fn what_nobody_came_back_for_is_removed() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        cut(&arrivals).await;
        assert_eq!(std::fs::read_dir(saved.0.join("Echo")).unwrap().count(), 1);
        tokio::time::sleep(KEPT * 2).await;
        assert!(arrivals.host.files.lock().await.is_empty());
    }

    #[tokio::test]
    async fn one_transfer_waits_for_the_one_before_it() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let (mut first, answering) =
            open(&arrivals, &[FileMessage::Offer(offer(FilePurpose::Kept, 5)), file(5)]).await;
        assert_eq!(said(&mut first).await, Some(FileMessage::Accept));
        let (mut second, _) = open(&arrivals, &[FileMessage::Offer(offer(FilePurpose::Kept, 0))]).await;
        tokio::task::yield_now().await;
        assert!(arrivals.host.files.try_lock().is_err());
        drop(first);
        answering.await.unwrap();
        assert_eq!(said(&mut second).await, Some(FileMessage::Accept));
    }

    #[tokio::test]
    async fn a_stream_that_ends_in_the_middle_of_a_message_was_sent_wrong() {
        // A header that says five bytes follow, and none or one of them.
        for part in [&[5, 0, 0, 0, 5][..], &[5, 0, 0, 0, 5, 1]] {
            assert!(matches!(next_file(&mut &part[..]).await, Some(Heard::Garbled)));
        }
        assert!(next_file(&mut &[][..]).await.is_none());
    }
}
