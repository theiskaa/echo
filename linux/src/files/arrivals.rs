//! The streams a viewer opens for files, on the computer it uses: `FileDoor` and `Arrivals`. Files sent to be kept are
//! saved in Downloads/Echo, one transfer at a time, and so are files dropped on the picture that nothing takes where
//! they were let go; what is pasted goes on the clipboard and is pasted here. What was copied here, or is dragged out
//! of the picture, is given to a viewer that fetches it. Whoever can't have what they ask is told so: a stream only cut
//! off would read as a lost connection there.

use super::offers::{Offers, Standing};
use super::pasted::{Copy, PICTURE_MOST, tidy};
use super::places::saved_folder;
use super::receive::{Arrival, Heard, Receiving};
use super::send::{End as Ended, Offered, Pacing, send};
use super::store::{Store, room, share_a_disk};
use super::walk::{Unsendable, Walk};
use crate::drags::windows;
use crate::host::{End, Host, How};
use crate::identity::KeyHash;
use crate::transport::{next_file, send_file};
use crate::wire::{FileFailure, FileMessage, FileOffer, FileOutcome, FilePurpose, FileRefusal, Lane};
use quinn::Connection;
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::pin::pin;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::time::Duration;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};
use tokio::sync::{mpsc, oneshot, watch};
use tokio::task::{JoinSet, spawn_blocking};
use tokio::time::{Instant, timeout};
use tracing::info;

// How long a new stream has to say what it is, as `FileDoor.firstWord`.
const FIRST_WORD: Duration = Duration::from_secs(5);
/// How long a fetch waits for its first answer, as `Fetches.answerWithin`.
pub(super) const ANSWER: Duration = Duration::from_secs(5);
// How long the other device has to end its side once a transfer is over, as a Mac gives it.
pub(super) const LAST_READ: Duration = Duration::from_secs(10);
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
pub type Held = HashMap<KeyHash, Kept<What>>;
/// What each device was fetching, the same way.
pub type Lent = HashMap<KeyHash, Kept<Arc<Offered>>>;

pub struct Kept<Of> {
    offer: FileOffer,
    what: Of,
    at: Instant,
}

pub enum What {
    // How it ended.
    Word(FileMessage),
    // What came of it.
    Part(Receiving),
}

/// A paste that came whole, to go on the clipboard and be pasted in turn with the viewer's input.
pub struct Paste {
    pub copy: Copy,
    /// Whether it may still go.
    pub goes: Box<dyn Fn() -> bool + Send>,
    pub done: oneshot::Sender<Pasted>,
}

/// Files that came whole, to be let go at a point of the display shown, in turn with the viewer's input: whether a
/// program there took them.
pub struct Landing {
    pub files: Vec<PathBuf>,
    pub at: (u16, u16),
    /// Whether they may still go.
    pub goes: Box<dyn Fn() -> bool + Send>,
    pub done: oneshot::Sender<bool>,
}

// What there was as a transfer was offered, which what is pasted or let go here waits on: how many breaks, and how many
// times the viewer pressed anything or was shown another display.
#[derive(Clone, Copy)]
struct Since {
    breaks: u64,
    acts: u64,
}

// Where dropped files are to be let go, once they are all here.
struct Spot {
    // Where they are kept for whoever takes them.
    kept: PathBuf,
    at: (u16, u16),
    since: Since,
    windows: Option<String>,
}

/// What became of a paste.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Pasted {
    Pasted,
    /// It is on the clipboard, and could go no further.
    Copied,
    Stopped,
    NotWritten,
}

/// One session's files.
#[derive(Clone)]
pub struct Arrivals {
    pub host: Arc<Host>,
    pub viewer: KeyHash,
    pub name: String,
    /// Where Downloads/Echo is, when there is a place for it.
    pub echo: Option<PathBuf>,
    /// Where pasted and dropped files wait for whoever takes them.
    pub pasted: Option<PathBuf>,
    pub locked: Arc<AtomicBool>,
    pub ended: watch::Receiver<End>,
    /// How many times the viewer let go or went quiet, or this computer was locked.
    pub breaks: Arc<AtomicU64>,
    /// How many times the viewer pressed anything, or was shown another display.
    pub acts: Arc<AtomicU64>,
    pub paste: Arc<dyn Fn(Paste) + Send + Sync>,
    pub land: Arc<dyn Fn(Landing) + Send + Sync>,
    pub offers: Arc<Offers>,
    pub pacing: Arc<Pacing>,
    /// How many times this computer was locked.
    pub locks: Arc<watch::Sender<u64>>,
}

impl Arrivals {
    /// Answers each stream until the connection closes, and returns once nothing is being written any more: a transfer
    /// is told by its stream's end, never dropped in the middle of one.
    pub async fn serve(self, connection: Connection) {
        let mut streams = JoinSet::new();
        while let Ok((say, hear)) = connection.accept_bi().await {
            while streams.try_join_next().is_some() {}
            // What waits here of a file goes after everything else that does.
            let _ = say.set_priority(-1);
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
        self.host.fetches.lock().await.remove(&self.viewer);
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
            // What is dragged out of the picture goes only from the computer it shows.
            FileMessage::Offer(offer) if offer.purpose == FilePurpose::Dragged => {
                Some(FileMessage::Failed(FileFailure::BadEntry))
            }
            FileMessage::Offer(offer) => {
                let since = (!self.locked.load(Ordering::Relaxed)).then(|| Since {
                    breaks: self.breaks.load(Ordering::Relaxed),
                    acts: self.acts.load(Ordering::Relaxed),
                });
                self.take(offer, since, &mut say, &mut hear).await
            }
            FileMessage::Resume(offer) => self.resume(offer, &mut say, &mut hear).await,
            FileMessage::Fetch { id } => self.give(id, &mut say, &mut hear).await,
            _ => return,
        };
        if let Some(word) = word {
            let _ = send_file(&mut say, &word).await;
        }
        let _ = say.shutdown().await;
        // What follows is read and left, as cutting the stream off could overtake the last word.
        let _ = timeout(LAST_READ, tokio::io::copy(&mut hear, &mut tokio::io::sink())).await;
    }

    // What a device sends, from its offer to its end: what is still to be said of it. A paste goes only while nothing
    // came between since its offer: none of the breaks but those there were `since`, none for a locked computer. A drop
    // is saved then.
    async fn take(
        &self,
        offer: FileOffer,
        since: Option<Since>,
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
        let is_paste = matches!(offer.purpose, FilePurpose::PastedFiles | FilePurpose::PastedPicture);
        let is_too_large = offer.purpose == FilePurpose::PastedPicture && offer.bytes > PICTURE_MOST;
        let folder = if is_paste { self.pasted.clone() } else { self.echo.clone() };
        let (bytes, items, at) = (offer.bytes, offer.items, (offer.x, offer.y));
        let spot = since.filter(|_| offer.purpose == FilePurpose::Dropped).zip(self.pasted.clone());
        let placed = spawn_blocking(move || {
            // What the device gives up by sending something new makes room for it.
            drop(before);
            if is_locked {
                return Err(FileRefusal::Locked);
            }
            if is_too_large {
                return Err(FileRefusal::NoRoom);
            }
            let folder = folder.ok_or(FileRefusal::CantUseFolder)?;
            // Kept apart only where they can be moved to that folder after all.
            let spot = spot.filter(|(_, kept)| lie_together(kept, &folder));
            let store = place(spot.as_ref().map_or(&folder, |(_, kept)| kept), bytes)?;
            Ok((store, spot.map(|(since, kept)| Spot { kept, at, since, windows: windows() })))
        });
        let (store, spot) = match placed.await.unwrap_or(Err(FileRefusal::CantUseFolder)) {
            Ok(placed) => placed,
            Err(refusal) => return refused(refusal),
        };
        info!("A transfer began: {items} items, {bytes} bytes");
        let _ = send_file(say, &FileMessage::Accept).await;
        let part = Receiving::new(offer.clone(), store);
        if is_paste {
            Some(self.paste(part, since, say, hear).await?.map_or_else(FileMessage::Failed, |name| {
                FileMessage::Landed { outcome: FileOutcome::OnClipboard, name }
            }))
        } else {
            self.run(&mut held, offer, part, false, spot, say, hear).await
        }
    }

    // What was offered under this number, given: a word when it isn't to be.
    async fn give(
        &self,
        id: u32,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        // Held to the end: it is one fetch at a time, whichever connection it is on.
        let mut lent = self.host.fetches.lock().await;
        if *self.ended.borrow() != End::No {
            return refused(FileRefusal::NotAllowed);
        }
        lent.remove(&self.viewer);
        let offered = match self.offers.take(id) {
            None => return refused(FileRefusal::Gone),
            Some(Standing::Copy(offered)) => offered,
            Some(Standing::Drag(files)) => {
                let (locked, ended) = (self.locked.clone(), self.ended.clone());
                let stops = move || locked.load(Ordering::Relaxed) || *ended.borrow() != End::No;
                let walk = match spawn_blocking(move || Walk::new(&files, stops)).await {
                    Ok(Ok(walk)) => walk,
                    Ok(Err(Unsendable::Stopped)) if self.locked.load(Ordering::Relaxed) => {
                        return refused(FileRefusal::Locked);
                    }
                    Ok(Err(Unsendable::Stopped)) => return Some(FileMessage::Failed(FileFailure::Cancelled)),
                    _ => {
                        info!("What was dragged out can't all be read, or is too much to send");
                        return Some(FileMessage::Failed(FileFailure::CouldntRead));
                    }
                };
                Arc::new(Offered { purpose: FilePurpose::Dragged, at: (0, 0), walk })
            }
        };
        self.lend(&mut lent, offered, Some(id), say, hear).await
    }

    // A fetch whose stream was cut, taken up.
    async fn give_on(
        &self,
        offer: FileOffer,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        // It may still be under way on the connection before.
        let mut lent = timeout(SETTLING, self.host.fetches.lock()).await.ok()?;
        // Left as it is for the next session.
        if *self.ended.borrow() != End::No {
            return None;
        }
        let Some(kept) = take_up(&mut lent, self.viewer, &offer) else { return refused(FileRefusal::Gone) };
        self.lend(&mut lent, kept.what, None, say, hear).await
    }

    // Gives what was offered under a number, or without one, the rest of what was cut, and keeps it if it is cut. One
    // taken up that a lock stops isn't offered again, as its number was another session's: it has to be copied again.
    async fn lend(
        &self,
        lent: &mut Lent,
        offered: Arc<Offered>,
        id: Option<u32>,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        // Counted first, so a lock from here on stops it.
        let mut locks = self.locks.subscribe();
        let before = *locks.borrow();
        // The place a drag was let go on stops waiting for it.
        let is_drag = offered.purpose == FilePurpose::Dragged;
        let again = || id.into_iter().filter(|_| !is_drag).for_each(|id| self.offers.again(id));
        if self.locked.load(Ordering::Relaxed) {
            again();
            return refused(FileRefusal::Locked);
        }
        // What ends it goes with it, so a wait for one end is also over, with an error, once there was another.
        let (mut ended, mut handed_over) = (self.ended.clone(), self.ended.clone());
        let stopped = async {
            tokio::select! {
                Ok(_) = locks.wait_for(|count| *count != before) => {}
                Ok(_) = ended.wait_for(|end| *end == End::Goodbye) => {}
            }
        };
        let gone = AtomicU64::new(0);
        let end = tokio::select! {
            end = send(&offered, id.is_none(), &self.pacing, &gone, || (), stopped, say, hear) => end,
            // The device is back on another connection, and takes it up there.
            Ok(_) = handed_over.wait_for(|end| *end == End::HandOver) => Ended::Cut,
        };
        if matches!(end, Ended::Landed(..)) && offered.purpose != FilePurpose::PastedPicture {
            let roots = &offered.walk.roots;
            self.host.landed(&self.name, &roots[0], roots.len(), How::Taken);
        } else if end == Ended::Failed(FileFailure::Cancelled) && *self.locks.borrow() != before {
            again();
        } else if matches!(end, Ended::Cut | Ended::Unanswered) && !is_drag {
            lent.insert(self.viewer, Kept { offer: offered.offer(), what: offered, at: Instant::now() });
            forget(&self.host, |host| &host.fetches);
        }
        None
    }

    // A paste: its first item's name once it is pasted, or why it wasn't; nothing when there is nobody to tell, or they
    // were told. It is never held: one that landed late could overwrite a newer copy here.
    async fn paste(
        &self,
        part: Receiving,
        since: Option<Since>,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<Result<String, FileFailure>> {
        let (arrival, part) = run(part, false, say, hear).await;
        let (Arrival::Saved { name, count }, Some(mut part)) = (arrival, part) else {
            info!("A paste ended before it arrived");
            return None;
        };
        let folder = self.pasted.clone()?;
        let ready = spawn_blocking(move || part.copy(&folder).map(|copy| (copy, part)));
        let (copy, part) = match ready.await.unwrap_or(Err(FileFailure::CouldntWrite)) {
            Ok(ready) => ready,
            Err(failure) => return Some(Err(failure)),
        };
        let are_files = matches!(copy, Copy::Files(_));
        let (locked, breaks, ended) = (self.locked.clone(), self.breaks.clone(), self.ended.clone());
        let goes = move || {
            !locked.load(Ordering::Relaxed)
                && since.is_some_and(|since| since.breaks == breaks.load(Ordering::Relaxed))
                && *ended.borrow() == End::No
        };
        let (done, pasted) = oneshot::channel();
        (self.paste)(Paste { copy, goes: Box::new(goes), done });
        // Not answered by an input that has stopped.
        let pasted = pasted.await.unwrap_or(Pasted::Stopped);
        info!("A paste of {count} items at the top ended: {pasted:?}");
        // Files stay for as long as they may be on the clipboard.
        if are_files && matches!(pasted, Pasted::Pasted | Pasted::Copied) {
            part.leave();
            let folder = self.pasted.clone();
            drop(spawn_blocking(move || folder.iter().for_each(|folder| tidy(folder))));
        } else {
            drop(spawn_blocking(move || drop(part)));
        }
        Some(match pasted {
            Pasted::Pasted => {
                // A picture only changes the clipboard, as pasted text does, and the banner says nothing of it.
                if are_files {
                    self.host.landed(&self.name, &name, count, How::Pasted);
                }
                Ok(name)
            }
            Pasted::Copied | Pasted::Stopped => Err(FileFailure::Cancelled),
            Pasted::NotWritten => Err(FileFailure::CouldntWrite),
        })
    }

    // A transfer whose stream was cut: its last word again, or it goes on from what came of it.
    async fn resume(
        &self,
        offer: FileOffer,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        // A paste sent here is never held, so what a copy names is one that was fetched.
        if matches!(offer.purpose, FilePurpose::PastedFiles | FilePurpose::PastedPicture) {
            return self.give_on(offer, say, hear).await;
        }
        // The one it means may still be arriving on the connection before, or being saved. It isn't called gone then:
        // the device would send it again, and it would be here twice.
        let mut held = timeout(SETTLING, self.host.files.lock()).await.ok()?;
        // Left as it is for the next session.
        if *self.ended.borrow() != End::No {
            return None;
        }
        let Some(kept) = take_up(&mut held, self.viewer, &offer) else { return refused(FileRefusal::Gone) };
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
            // Dropped files are saved then, as what is there may be another thing by now.
            Ok(part) => self.run(&mut held, offer, part, true, None, say, hear).await,
            Err(refusal) => refused(refusal),
        }
    }

    // Runs a transfer to its end, and keeps what came of it for the device to come back to: its last word, when that is
    // still to be said.
    async fn run(
        &self,
        held: &mut Held,
        offer: FileOffer,
        part: Receiving,
        is_resumed: bool,
        spot: Option<Spot>,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Option<FileMessage> {
        let began = Instant::now();
        let (arrival, part) = run(part, is_resumed, say, hear).await;
        let (what, word) = match (arrival, part) {
            (Arrival::Saved { name, count }, part) => {
                info!("A transfer arrived: {count} items at the top, {:.1} s", began.elapsed().as_secs_f32());
                // Files dropped here that nothing took are saved as those sent to be kept are: the other device says
                // that they were dropped on this computer, which is true, and the banner here where they are.
                let is_drop = offer.purpose == FilePurpose::Dropped;
                let outcome = if is_drop { FileOutcome::Dropped } else { FileOutcome::Saved };
                let put = if is_drop { self.let_go(part?, name, spot).await } else { Ok((name, How::Saved)) };
                let word = put.map_or_else(FileMessage::Failed, |(name, how)| {
                    self.host.landed(&self.name, &name, count, how);
                    FileMessage::Landed { outcome, name }
                });
                (What::Word(word.clone()), Some(word))
            }
            // It is told already.
            (Arrival::Failed(failure), _) => {
                info!("A transfer ended before it arrived: {failure:?}");
                (What::Word(FileMessage::Failed(failure)), None)
            }
            (Arrival::Cut, part) => {
                info!("A transfer was cut short");
                (What::Part(part?), None)
            }
        };
        held.insert(self.viewer, Kept { offer, what, at: Instant::now() });
        forget(&self.host, |host| &host.files);
        word
    }

    // Lets dropped files go where the viewer did, while that is still there and the viewer did nothing since; saves
    // them when no program takes them. The first one's name, and how they went.
    async fn let_go(&self, part: Receiving, name: String, spot: Option<Spot>) -> Result<(String, How), FileFailure> {
        let echo = self.echo.clone().ok_or(FileFailure::CouldntWrite)?;
        let ready = spawn_blocking(move || {
            let mut part = part;
            let spot = spot.filter(|spot| spot.windows.is_some() && spot.windows == windows());
            let spot = spot.and_then(|spot| part.set_apart(&spot.kept).ok().map(|files| (spot, files)));
            (part, spot)
        });
        let (mut part, spot) = ready.await.map_err(|_| FileFailure::CouldntWrite)?;
        if let Some((Spot { kept, at, since, .. }, files)) = spot {
            let (locked, ended) = (self.locked.clone(), self.ended.clone());
            let (breaks, acts) = (self.breaks.clone(), self.acts.clone());
            let goes = move || {
                !locked.load(Ordering::Relaxed)
                    && breaks.load(Ordering::Relaxed) == since.breaks
                    && acts.load(Ordering::Relaxed) == since.acts
                    && *ended.borrow() == End::No
            };
            let (done, is_taken) = oneshot::channel();
            (self.land)(Landing { files, at, goes: Box::new(goes), done });
            // Not answered by an input that has stopped.
            let is_taken = is_taken.await.unwrap_or(false);
            info!("Files were let go: taken there {is_taken}");
            if is_taken {
                part.leave();
                drop(spawn_blocking(move || tidy(&kept)));
                return Ok((name, How::Dropped));
            }
        }
        let saved = spawn_blocking(move || part.save(&echo)).await;
        saved.unwrap_or(Err(FileFailure::CouldntWrite)).map(|name| (name, How::Saved))
    }
}

// Whether both folders are there, and what is in one can be moved to the other.
fn lie_together(one: &Path, other: &Path) -> bool {
    matches!((saved_folder(one), saved_folder(other)), (Ok(one), Ok(other)) if share_a_disk(&one, &other))
}

// What a device left when its link was cut, if it began with this offer and its time isn't up.
fn take_up<Of>(held: &mut HashMap<KeyHash, Kept<Of>>, viewer: KeyHash, offer: &FileOffer) -> Option<Kept<Of>> {
    let is_it = held.get(&viewer).is_some_and(|kept| kept.offer == *offer && kept.at.elapsed() < KEPT);
    is_it.then(|| held.remove(&viewer)).flatten()
}

// Removes what was kept just now once its time is up and no transfer is under way.
fn forget<Of: Send + 'static>(
    host: &Arc<Host>,
    held: impl Fn(&Host) -> &tokio::sync::Mutex<HashMap<KeyHash, Kept<Of>>> + Send + Sync + 'static,
) {
    let host = Arc::downgrade(host);
    tokio::spawn(async move {
        tokio::time::sleep(KEPT).await;
        if let Some(host) = host.upgrade() {
            let mut held = held(&host).lock().await;
            let old: Vec<_> = held.extract_if(|_, kept| kept.at.elapsed() >= KEPT).collect();
            drop(spawn_blocking(move || drop(old)));
        }
    });
}

fn refused(refusal: FileRefusal) -> Option<FileMessage> {
    info!("A transfer was refused: {refusal:?}");
    Some(FileMessage::Refuse(refusal))
}

// The folder a transfer arrives in, in the one it is saved in, once there is room for it.
pub(super) fn place(folder: &Path, bytes: u64) -> Result<Store, FileRefusal> {
    let cant = |error| {
        info!("The folder to save in can't be used: {error}");
        FileRefusal::CantUseFolder
    };
    let saved = saved_folder(folder).map_err(cant)?;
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
// given up in the middle of a message would lose its place. What came of it is given back, but of one that failed.
pub(super) async fn run(
    mut part: Receiving,
    is_resumed: bool,
    say: &mut (impl AsyncWrite + Unpin),
    hear: &mut (impl AsyncRead + Unpin),
) -> (Arrival, Option<Receiving>) {
    let (hand, heard) = mpsc::channel(WAITING);
    let (tell, mut told) = mpsc::unbounded_channel();
    let taking = spawn_blocking(move || {
        let arrival = part.run(is_resumed, heard, &tell);
        let part = (!matches!(arrival, Arrival::Failed(_))).then_some(part);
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
    use super::super::Walk;
    use crate::session::MonoClock;
    use crate::wire::FileItem;
    use sha2::{Digest, Sha256};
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
        let (pasted, breaks) = (Some(saved.0.join("pasted")), Arc::default());
        let paste: Arc<dyn Fn(Paste) + Send + Sync> = Arc::new(|_| {});
        let (acts, land): (_, Arc<dyn Fn(Landing) + Send + Sync>) = (Arc::default(), Arc::new(|_| {}));
        let (viewer, name) = (KeyHash([5; 32]), "Ipad".to_owned());
        let (offers, locks) = (Arc::default(), Arc::default());
        let pacing = Arc::new(Pacing::new(MonoClock::new(), Some(mpsc::unbounded_channel().0)));
        let session = Arrivals {
            host,
            viewer,
            name,
            echo,
            pasted,
            locked,
            ended,
            breaks,
            acts,
            paste,
            land,
            offers,
            pacing,
            locks,
        };
        (session, end)
    }

    // Pastes whatever may go, and shows it.
    fn pasting(arrivals: &mut Arrivals) -> mpsc::UnboundedReceiver<Copy> {
        let (show, shown) = mpsc::unbounded_channel();
        arrivals.paste = Arc::new(move |paste: Paste| {
            let goes = (paste.goes)();
            paste.done.send(if goes { Pasted::Pasted } else { Pasted::Stopped }).unwrap();
            if goes {
                show.send(paste.copy).unwrap();
            }
        });
        shown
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
            (
                FileMessage::Offer(offer(FilePurpose::PastedPicture, PICTURE_MOST + 1)),
                FileMessage::Refuse(FileRefusal::NoRoom),
            ),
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
    async fn pasted_files_go_on_the_clipboard_under_their_own_names_and_are_kept() {
        let saved = Saved::new();
        let (mut arrivals, _end) = session(&saved);
        let mut pasted = pasting(&mut arrivals);
        for _ in 0..2 {
            let pastes = FileMessage::Offer(offer(FilePurpose::PastedFiles, 0));
            let (mut stream, _) = open(&arrivals, &[pastes, file(0), FileMessage::Done]).await;
            assert_eq!(said(&mut stream).await, Some(FileMessage::Accept));
            let landed = FileMessage::Landed { outcome: FileOutcome::OnClipboard, name: "a".to_owned() };
            assert_eq!(said(&mut stream).await, Some(landed));
            drop(arrivals.host.files.lock().await);
            let Some(Copy::Files(paths)) = pasted.recv().await else { panic!("no files were pasted") };
            assert!(paths[0].starts_with(saved.0.join("pasted")) && paths[0].ends_with("a") && paths[0].exists());
        }
        assert_eq!(std::fs::read_dir(saved.0.join("pasted")).unwrap().count(), 2);
    }

    #[tokio::test]
    async fn files_on_the_clipboard_stay_though_they_werent_pasted() {
        let saved = Saved::new();
        let (mut arrivals, _end) = session(&saved);
        for (pasted, left) in [(Pasted::NotWritten, 0), (Pasted::Stopped, 0), (Pasted::Copied, 1)] {
            arrivals.paste = Arc::new(move |paste: Paste| paste.done.send(pasted).unwrap());
            let pastes = FileMessage::Offer(offer(FilePurpose::PastedFiles, 0));
            let (stream, answering) = open(&arrivals, &[pastes, file(0), FileMessage::Done]).await;
            drop(stream);
            answering.await.unwrap();
            let kept = || std::fs::read_dir(saved.0.join("pasted")).unwrap().count();
            // What isn't kept is removed beside this.
            timeout(Duration::from_secs(5), async {
                while kept() != left {
                    tokio::task::yield_now().await;
                }
            })
            .await
            .unwrap();
        }
    }

    #[tokio::test]
    async fn a_pasted_picture_is_one_other_programs_take() {
        let saved = Saved::new();
        let (mut arrivals, _end) = session(&saved);
        let mut pasted = pasting(&mut arrivals);
        for (bytes, is_taken) in [(&b"\x89PNG\r\n\x1a\n"[..], true), (b"\0\0\0\x18ftypheic", false)] {
            let size = bytes.len() as u64;
            let sent = [
                FileMessage::Offer(offer(FilePurpose::PastedPicture, size)),
                file(size),
                FileMessage::Data(bytes.to_vec()),
                FileMessage::Done,
            ];
            let (mut stream, _) = open(&arrivals, &sent).await;
            assert_eq!(said(&mut stream).await, Some(FileMessage::Accept));
            let word = said(&mut stream).await;
            if is_taken {
                assert!(matches!(word, Some(FileMessage::Landed { outcome: FileOutcome::OnClipboard, .. })));
                assert_eq!(pasted.recv().await, Some(Copy::Picture("image/png", bytes.to_vec())));
            } else {
                // Any other word but this would have it sent again with each paste.
                assert_eq!(word, Some(FileMessage::Failed(FileFailure::BadEntry)));
            }
        }
    }

    #[tokio::test]
    async fn a_paste_never_lands_after_a_let_go_a_lock_or_a_stop() {
        let breaks: [fn(&Arrivals, &watch::Sender<End>); 3] = [
            |arrivals, _| arrivals.breaks.store(1, Ordering::Relaxed),
            |arrivals, _| arrivals.locked.store(true, Ordering::Relaxed),
            |_, end| end.send(End::Goodbye).unwrap(),
        ];
        for comes_between in breaks {
            let saved = Saved::new();
            let (mut arrivals, end) = session(&saved);
            let _pasted = pasting(&mut arrivals);
            let pastes = FileMessage::Offer(offer(FilePurpose::PastedFiles, 0));
            let (mut stream, answering) = open(&arrivals, &[pastes, file(0)]).await;
            assert_eq!(said(&mut stream).await, Some(FileMessage::Accept));
            comes_between(&arrivals, &end);
            send_file(&mut stream, &FileMessage::Done).await.unwrap();
            assert_eq!(said(&mut stream).await, Some(FileMessage::Failed(FileFailure::Cancelled)));
            drop(stream);
            answering.await.unwrap();
        }
    }

    #[tokio::test]
    async fn dropped_files_go_where_they_were_let_go_or_are_saved_when_something_came_between() {
        let nothing: fn(&Arrivals) = |_| {};
        for (comes_between, is_there) in [
            (nothing, true),
            (|arrivals| arrivals.acts.store(1, Ordering::Relaxed), false),
            (|arrivals| arrivals.breaks.store(1, Ordering::Relaxed), false),
            (|arrivals| arrivals.locked.store(true, Ordering::Relaxed), false),
        ] {
            let saved = Saved::new();
            let (mut arrivals, _end) = session(&saved);
            let (show, mut shown) = mpsc::unbounded_channel();
            arrivals.land = Arc::new(move |landing: Landing| {
                show.send((landing.files, landing.at)).unwrap();
                landing.done.send((landing.goes)()).unwrap();
            });
            let dropped = FileOffer { x: 5, y: 6, ..offer(FilePurpose::Dropped, 0) };
            let (mut stream, _) = open(&arrivals, &[FileMessage::Offer(dropped), file(0)]).await;
            assert_eq!(said(&mut stream).await, Some(FileMessage::Accept));
            comes_between(&arrivals);
            send_file(&mut stream, &FileMessage::Done).await.unwrap();
            let landed = FileMessage::Landed { outcome: FileOutcome::Dropped, name: "a".to_owned() };
            assert_eq!(said(&mut stream).await, Some(landed));
            let (files, at) = shown.recv().await.unwrap();
            assert_eq!((files[0].exists(), at), (is_there, (5, 6)));
            assert_eq!(saved.0.join("Echo/a").exists(), !is_there);
        }
    }

    #[tokio::test]
    async fn what_was_dragged_out_is_looked_through_as_it_is_fetched_and_never_offered_again() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let file = saved.0.join("a");
        arrivals.offers.stand_drag(vec![file.clone()], Vec::new());
        std::fs::write(&file, "hello").unwrap();
        let (mut stream, answering) = open(&arrivals, &[FileMessage::Fetch { id: 1 }]).await;
        assert_eq!(said(&mut stream).await, Some(FileMessage::Offer(offer(FilePurpose::Dragged, 5))));
        arrivals.locks.send_modify(|count| *count += 1);
        assert_eq!(said(&mut stream).await, Some(FileMessage::Failed(FileFailure::Cancelled)));
        drop(stream);
        answering.await.unwrap();
        assert!(!arrivals.offers.goes_again());

        arrivals.offers.stand_drag(vec![saved.0.join("gone")], Vec::new());
        let failed = Some(FileMessage::Failed(FileFailure::CouldntRead));
        assert_eq!(asked(&arrivals, FileMessage::Fetch { id: 2 }).await, failed);

        arrivals.offers.stand_drag(vec![file], Vec::new());
        arrivals.locked.store(true, Ordering::Relaxed);
        let locked = Some(FileMessage::Refuse(FileRefusal::Locked));
        assert_eq!(asked(&arrivals, FileMessage::Fetch { id: 3 }).await, locked);
    }

    #[tokio::test]
    async fn what_was_copied_is_given_once_and_a_lock_stops_it() {
        let saved = Saved::new();
        let (arrivals, _end) = session(&saved);
        let copy = || Offered { purpose: FilePurpose::PastedPicture, at: (0, 0), walk: Walk::picture(vec![1; 9]) };
        let fetch = |id| FileMessage::Fetch { id };
        arrivals.offers.stand(copy(), arrivals.offers.count());
        assert_eq!(asked(&arrivals, fetch(2)).await, GONE);
        let landed = FileMessage::Landed { outcome: FileOutcome::OnClipboard, name: "Picture.png".to_owned() };
        let (mut stream, _) = open(&arrivals, &[fetch(1), FileMessage::Accept, landed]).await;
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Offer(_))));
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Entry { .. })));
        assert_eq!(said(&mut stream).await, Some(FileMessage::Data(vec![1; 9])));
        assert_eq!(said(&mut stream).await, Some(FileMessage::Done));
        assert_eq!(asked(&arrivals, fetch(1)).await, GONE);
        assert!(!arrivals.offers.goes_again());

        arrivals.offers.stand(copy(), arrivals.offers.count());
        let (mut stream, answering) = open(&arrivals, &[fetch(2)]).await;
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Offer(_))));
        arrivals.locks.send_modify(|count| *count += 1);
        assert_eq!(said(&mut stream).await, Some(FileMessage::Failed(FileFailure::Cancelled)));
        drop(stream);
        answering.await.unwrap();
        assert!(arrivals.offers.goes_again());

        arrivals.offers.stand(copy(), arrivals.offers.count());
        arrivals.locked.store(true, Ordering::Relaxed);
        assert_eq!(asked(&arrivals, fetch(3)).await, Some(FileMessage::Refuse(FileRefusal::Locked)));
        assert!(arrivals.offers.goes_again());
    }

    #[tokio::test]
    async fn a_fetch_is_kept_only_for_the_device_that_comes_back_itself() {
        let saved = Saved::new();
        // Which of two waits that are both over is heard first is left to chance, so it is asked often.
        for turn in 0..40 {
            let (arrivals, end) = session(&saved);
            // More than there is credit for, so it waits.
            let walk = Walk::picture(vec![1; 1 << 20]);
            arrivals.offers.stand(Offered { purpose: FilePurpose::PastedPicture, at: (0, 0), walk }, 0);
            let (mut stream, answering) = open(&arrivals, &[FileMessage::Fetch { id: 1 }, FileMessage::Accept]).await;
            said(&mut stream).await;
            said(&mut stream).await;
            let is_back = turn % 2 == 0;
            end.send(if is_back { End::HandOver } else { End::Goodbye }).unwrap();
            drop(end);
            let mut last = None;
            while let Some(message) = said(&mut stream).await {
                last = Some(message);
            }
            drop(stream);
            answering.await.unwrap();
            assert_eq!(last == Some(FileMessage::Failed(FileFailure::Cancelled)), !is_back);
            assert_eq!(arrivals.host.fetches.lock().await.len(), usize::from(is_back));
        }
    }

    #[tokio::test]
    async fn a_fetch_that_was_cut_goes_on_when_the_device_comes_back() {
        let saved = Saved::new();
        let (mut arrivals, end) = session(&saved);
        let copy = || Offered { purpose: FilePurpose::PastedPicture, at: (0, 0), walk: Walk::picture(vec![1; 9]) };
        let offer = copy().offer();
        arrivals.offers.stand(copy(), arrivals.offers.count());
        // Still under way as the device is back on another connection.
        let (mut stream, answering) = open(&arrivals, &[FileMessage::Fetch { id: 1 }, FileMessage::Accept]).await;
        assert_eq!(said(&mut stream).await, Some(FileMessage::Offer(offer.clone())));
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Entry { .. })));
        let (_next_end, ended) = watch::channel(End::No);
        let next = Arrivals { ended, offers: Arc::default(), ..arrivals.clone() };
        end.send(End::HandOver).unwrap();
        drop(stream);
        answering.await.unwrap();

        arrivals.viewer = KeyHash([6; 32]);
        let resume = || FileMessage::Resume(offer.clone());
        let held = FileMessage::Held { item: 0, offset: 0, digest: Sha256::digest([]).into() };
        let another = Arrivals { ended: next.ended.clone(), ..arrivals };
        assert_eq!(asked(&another, resume()).await, GONE);
        // Cut again, and then to its end.
        for is_last in [false, true] {
            let (mut stream, answering) = open(&next, &[resume(), held.clone()]).await;
            assert_eq!(said(&mut stream).await, Some(FileMessage::From { offset: 0 }));
            assert!(matches!(said(&mut stream).await, Some(FileMessage::Entry { .. })));
            assert_eq!(said(&mut stream).await, Some(FileMessage::Data(vec![1; 9])));
            assert_eq!(said(&mut stream).await, Some(FileMessage::Done));
            if is_last {
                let landed = FileMessage::Landed { outcome: FileOutcome::OnClipboard, name: "a".to_owned() };
                send_file(&mut stream, &landed).await.unwrap();
            }
            drop(stream);
            answering.await.unwrap();
        }
        assert_eq!(asked(&next, resume()).await, GONE);

        // A lock refuses it, and it is over.
        let kept = |offer| Kept { offer, what: Arc::new(copy()), at: Instant::now() };
        next.host.fetches.lock().await.insert(next.viewer, kept(offer.clone()));
        next.locked.store(true, Ordering::Relaxed);
        assert_eq!(asked(&next, resume()).await, Some(FileMessage::Refuse(FileRefusal::Locked)));
        assert!(next.host.fetches.lock().await.is_empty() && !next.offers.goes_again());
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

    #[tokio::test]
    async fn dropped_files_that_were_cut_and_taken_up_are_only_saved() {
        let saved = Saved::new();
        let (mut arrivals, _end) = session(&saved);
        arrivals.land = Arc::new(|_| panic!("they were let go"));
        let dropped = || offer(FilePurpose::Dropped, 0);
        let (stream, answering) = open(&arrivals, &[FileMessage::Offer(dropped())]).await;
        drop(stream);
        answering.await.unwrap();
        let (mut stream, _) = open(&arrivals, &[FileMessage::Resume(dropped())]).await;
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Held { .. })));
        for message in [FileMessage::From { offset: 0 }, file(0), FileMessage::Done] {
            send_file(&mut stream, &message).await.unwrap();
        }
        assert!(matches!(said(&mut stream).await, Some(FileMessage::Landed { .. })));
        assert!(saved.0.join("Echo/a").exists());
        assert_eq!(std::fs::read_dir(saved.0.join("pasted")).unwrap().count(), 0);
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
