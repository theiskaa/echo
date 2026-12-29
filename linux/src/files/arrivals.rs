//! The streams a viewer opens for files, on the computer it uses: `FileDoor` and `Arrivals`. Files sent to be kept, or
//! dropped on the picture, are saved in Downloads/Echo, one transfer at a time. Nothing else is taken from a viewer or
//! given to one yet, and whoever asks is told so: a stream only cut off would read as a lost connection there.

use super::places::saved_folder;
use super::receive::{Arrival, Heard, landed, receive};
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
use std::time::{Duration, Instant};
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};
use tokio::sync::{mpsc, watch};
use tokio::task::{JoinSet, spawn_blocking};
use tokio::time::timeout;
use tracing::info;

// How long a new stream has to say what it is, as `FileDoor.firstWord`.
const FIRST_WORD: Duration = Duration::from_secs(5);
// How long the other device has to end its side once a transfer is over, as a Mac gives it.
const LAST_READ: Duration = Duration::from_secs(10);
// How long the last word on a transfer is kept for a device whose link was cut before it heard it: longer than a
// viewer asks for it, which is 120 s.
const WORD_KEPT: Duration = Duration::from_secs(125);
// The room a transfer leaves on the disk, as `Room.spare`.
const SPARE: u64 = 1_000_000_000;
// Messages read but not taken yet. The credit bounds their bytes; this only lets the next be read while one is written.
const WAITING: usize = 4;

/// How each device's last transfer ended.
pub type LastWords = HashMap<KeyHash, LastWord>;

pub struct LastWord {
    offer: FileOffer,
    word: FileMessage,
    at: Instant,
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
    }

    async fn answer(&self, mut say: impl AsyncWrite + Unpin, mut hear: impl AsyncRead + Unpin) {
        let Ok(Some(first)) = timeout(FIRST_WORD, first(&mut hear)).await else { return };
        let word = match first {
            FileMessage::Offer(offer) if matches!(offer.purpose, FilePurpose::Kept | FilePurpose::Dropped) => {
                self.keep(offer, &mut say, &mut hear).await.err().map(FileMessage::Refuse)
            }
            // What is dragged out of the picture goes only from the computer it shows.
            FileMessage::Offer(offer) if offer.purpose == FilePurpose::Dragged => {
                Some(FileMessage::Failed(FileFailure::BadEntry))
            }
            FileMessage::Offer(_) => Some(FileMessage::Refuse(FileRefusal::CantUseFolder)),
            // Asked once no transfer is under way: the one it means may still be being saved, its connection just cut.
            FileMessage::Resume(offer) => {
                let words = self.host.files.lock().await;
                let last = words.get(&self.viewer).filter(|last| last.offer == offer && last.at.elapsed() < WORD_KEPT);
                Some(last.map_or(FileMessage::Refuse(FileRefusal::Gone), |last| last.word.clone()))
            }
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

    // Files to save, from their offer to their last word: or why they are refused.
    async fn keep(
        &self,
        offer: FileOffer,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Result<(), FileRefusal> {
        // Held to the end: it is one transfer at a time, whichever connection it is on.
        let mut words = self.host.files.lock().await;
        let refused = |refusal| {
            info!("A transfer was refused: {refusal:?}");
            refusal
        };
        // What an ending session is offered changes nothing for the next.
        if *self.ended.borrow() != End::No {
            return Err(refused(FileRefusal::NotAllowed));
        }
        words.retain(|_, last| last.at.elapsed() < WORD_KEPT);
        words.remove(&self.viewer);
        if self.locked.load(Ordering::Relaxed) {
            return Err(refused(FileRefusal::Locked));
        }
        let (bytes, echo) = (offer.bytes, self.echo.clone().ok_or(FileRefusal::CantUseFolder)?);
        let store = spawn_blocking(move || place(&echo, bytes)).await.unwrap_or(Err(FileRefusal::CantUseFolder));
        let store = store.map_err(refused)?;
        info!("A transfer began: {} items, {bytes} bytes", offer.items);
        let began = Instant::now();
        let _ = send_file(say, &FileMessage::Accept).await;
        let arrival = run(offer.clone(), store, say, hear).await;
        let word = match arrival {
            Arrival::Saved { name, count } => {
                info!("A transfer was saved: {count} items at the top, {:.1} s", began.elapsed().as_secs_f32());
                self.host.landed(&self.name, &name, count);
                landed(offer.purpose, name)
            }
            Arrival::Failed(failure) => {
                info!("A transfer ended before it arrived: {failure:?}");
                FileMessage::Failed(failure)
            }
            Arrival::Cut => {
                info!("A transfer was cut short");
                return Ok(());
            }
        };
        words.insert(self.viewer, LastWord { offer, word, at: Instant::now() });
        Ok(())
    }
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
// given up in the middle of a message would lose its place.
async fn run(
    offer: FileOffer,
    store: Store,
    say: &mut (impl AsyncWrite + Unpin),
    hear: &mut (impl AsyncRead + Unpin),
) -> Arrival {
    let (hand, heard) = mpsc::channel(WAITING);
    let (tell, mut told) = mpsc::unbounded_channel();
    let taking = spawn_blocking(move || receive(offer, store, heard, &tell));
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
    taking.await.unwrap_or(Arrival::Failed(FileFailure::CouldntWrite))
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
