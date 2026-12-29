//! What was copied on the computer that is open, brought here once control stops, and what is dragged out of its
//! picture: `BringRule`, `TakeGate` and `Fetches`. Up to 32 MiB of a copy comes by itself, and more once the person
//! asks for it. One comes at a time.

use super::arrivals::{ANSWER, LAST_READ, place, run};
use super::pasted::{Copy, PICTURE_MOST, addresses, tidy};
use super::places::clear;
use super::receive::{Arrival, Heard, Receiving};
use super::transfers::{TELL_EVERY, percent};
use crate::clipboard::{self, Copied, Crossed, Files, Here, Put, Shareable};
use crate::transport::{next_file, open_file_lane, send_file};
use crate::wire::{DragItem, FileFailure, FileMessage, FileOffer, FileOutcome, FilePurpose, FileRefusal};
use quinn::Connection;
use std::path::{Path, PathBuf};
use std::sync::atomic::Ordering;
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::time::{Duration, Instant};
use tokio::io::{AsyncRead, AsyncWrite, AsyncWriteExt};
use tokio::sync::{Notify, oneshot, watch};
use tokio::task::spawn_blocking;
use tokio::time::{interval_at, timeout};
use tracing::info;

// The most that comes by itself, as `BringRule.most`: the person may have copied it only to paste it there.
const ALONE_MOST: u64 = 32 << 20;
// How long after a let go an offer may answer it, as `BringRule.within`.
const WITHIN: Duration = Duration::from_secs(15);
// How long one that comes by itself does so unseen, as `VisitFiles.fetchDelay`: a small one is here by then.
const SHOWN_AFTER: Duration = Duration::from_millis(500);

/// What the other computer offers of what was copied there.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Offer {
    pub id: u32,
    pub purpose: FilePurpose,
    pub items: u32,
    pub bytes: u64,
    pub name: String,
}

/// Where a copy has got to on its way here.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Report {
    pub offer: Offer,
    pub stage: Stage,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Stage {
    /// It waits for the person to ask for it.
    Asking,
    /// It no longer does.
    PutAway,
    /// How much of it came, of 100.
    Coming(u8),
    Ended(End),
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum End {
    Copied,
    /// Dragged out, they were let go on a program here, which has them from here on.
    Placed,
    /// Something was copied here since. Files are shown in their folder instead, and a picture goes nowhere.
    NewerHere,
    /// A picture larger than one is held.
    TooBig,
    /// Here or there.
    Refused(FileRefusal),
    Failed(FileFailure),
    /// The clipboard here couldn't be written. The files are shown in their folder instead.
    NotOnClipboard,
    NoRoomHere,
    CantSaveHere,
    /// The connection dropped.
    Cut,
    NoAnswer,
}

struct Wanted {
    offer: Offer,
    /// What had been copied here as it was asked for.
    since: u64,
    is_asked: bool,
    /// Where it goes when it was dragged out of the picture, and not to the clipboard.
    place: Option<Place>,
}

struct Place {
    items: Vec<DragItem>,
    /// Told of them once they came. Let go of unsaid, they don't.
    hand: oneshot::Sender<Brought>,
}

/// Files dragged out of the picture that are here now.
pub struct Brought {
    pub files: Vec<PathBuf>,
    /// Told once they are let go on a program. Let go of unsaid, they are removed.
    pub placed: oneshot::Sender<()>,
}

#[derive(Clone, Copy, Default, PartialEq, Eq)]
enum State {
    #[default]
    Coming,
    Stopped,
    /// It has the clipboard, and can't be stopped any more.
    Landing,
}

struct Coming {
    id: u32,
    is_asked: bool,
    state: Arc<watch::Sender<State>>,
    /// A newer copy takes its place, and nothing more is said of it.
    is_replaced: bool,
}

// Stops what comes, or lets it have the clipboard: whichever is first.
fn becomes(state: &watch::Sender<State>, next: State) -> bool {
    state.send_if_modified(|state| {
        let is_free = *state == State::Coming;
        if is_free {
            *state = next;
        }
        is_free
    })
}

#[derive(Default)]
struct Queue {
    /// The let goes the next offer may answer: when, and what had been copied here.
    let_goes: Vec<(Instant, u64)>,
    asking: Option<Offer>,
    waiting: Option<Wanted>,
    /// Dragged out. A program waits for it, so it goes before a copy.
    dragged: Option<Wanted>,
    coming: Option<Coming>,
}

#[derive(Debug, PartialEq, Eq)]
enum Choice {
    Bring,
    Ask,
    TooBig,
    Leave,
}

impl Queue {
    // What becomes of an offer: one a let go, so that the other computer can't push them at will.
    fn offered(&mut self, offer: Offer, now: Instant) -> Choice {
        let mut let_goes = std::mem::take(&mut self.let_goes);
        let_goes.retain(|(at, _)| now.duration_since(*at) <= WITHIN);
        let Some(&(_, since)) = let_goes.first() else { return Choice::Leave };
        self.asking = None;
        if offer.purpose == FilePurpose::PastedPicture && offer.bytes > PICTURE_MOST {
            return Choice::TooBig;
        }
        // Which let go it answers can't be told, so neither whether something copied here is newer.
        let is_unclear = let_goes.iter().any(|(_, other)| *other != since);
        if offer.bytes > ALONE_MOST || is_unclear {
            self.asking = Some(offer);
            return Choice::Ask;
        }
        self.replace();
        // What the person asked for goes first.
        if self.waiting.is_some() {
            return Choice::Leave;
        }
        self.waiting = Some(Wanted { offer, since, is_asked: false, place: None });
        Choice::Bring
    }

    // Something newer was copied there: what comes by itself is no longer wanted.
    fn replace(&mut self) {
        self.waiting.take_if(|waiting| !waiting.is_asked);
        if let Some(coming) = self.coming.as_mut().filter(|coming| !coming.is_asked) {
            coming.is_replaced |= becomes(&coming.state, State::Stopped);
        }
    }

    // The person asks for the copy of this number.
    fn bring(&mut self, id: u32, since: u64) -> bool {
        let Some(offer) = self.asking.take_if(|asking| asking.id == id) else { return false };
        self.waiting = Some(Wanted { offer, since, is_asked: true, place: None });
        true
    }

    fn next(&mut self) -> Option<(Wanted, Arc<watch::Sender<State>>)> {
        let wanted = self.dragged.take().or_else(|| self.waiting.take())?;
        let state = Arc::default();
        self.coming = Some(Coming {
            id: wanted.offer.id,
            is_asked: wanted.is_asked,
            state: Arc::clone(&state),
            is_replaced: false,
        });
        Some((wanted, state))
    }
}

/// What one visit brings here.
pub struct Brings {
    queue: Mutex<Queue>,
    wake: Notify,
    here: Arc<Here>,
    crossed: Arc<Mutex<Crossed>>,
    /// Where it waits, when there is a place for it.
    folder: Option<PathBuf>,
    tell: Box<dyn Fn(Report) + Send + Sync>,
}

impl Brings {
    /// `tell` hears how each goes.
    pub fn new(
        here: Arc<Here>,
        crossed: Arc<Mutex<Crossed>>,
        folder: Option<PathBuf>,
        tell: impl Fn(Report) + Send + Sync + 'static,
    ) -> Arc<Self> {
        Arc::new(Self {
            queue: Mutex::default(),
            wake: Notify::new(),
            here,
            crossed,
            folder,
            tell: Box::new(tell),
        })
    }

    fn queue(&self) -> MutexGuard<'_, Queue> {
        self.queue.lock().unwrap_or_else(PoisonError::into_inner)
    }

    // Said under the queue's lock, so that what is said last is what is so.
    fn say(&self, _: &Queue, offer: &Offer, stage: Stage) {
        (self.tell)(Report { offer: offer.clone(), stage });
    }

    /// Control stopped, with so much copied here: an offer may follow.
    pub fn let_go(&self, since: u64) {
        self.queue().let_goes.push((Instant::now(), since));
    }

    pub fn offered(&self, offer: Offer) {
        let mut queue = self.queue();
        let choice = queue.offered(offer.clone(), Instant::now());
        info!("{} items copied there are offered, {} bytes: {choice:?}", offer.items, offer.bytes);
        match choice {
            Choice::Bring => self.wake.notify_one(),
            // Said once what is on its way is here.
            Choice::Ask if queue.coming.is_some() => {}
            Choice::Ask => self.say(&queue, &offer, Stage::Asking),
            Choice::TooBig => self.say(&queue, &offer, Stage::Ended(End::TooBig)),
            Choice::Leave => {}
        }
    }

    /// Text was copied there since: no copy from before comes by itself or waits to be asked for.
    pub fn text_copied(&self) {
        let mut queue = self.queue();
        queue.replace();
        if let Some(offer) = queue.asking.take() {
            self.say(&queue, &offer, Stage::PutAway);
        }
    }

    /// The person asks for the copy of this number.
    pub fn bring(&self, id: u32) {
        let since = self.here.made();
        if self.queue().bring(id, since) {
            self.wake.notify_one();
        }
    }

    /// Files dragged out of the picture under this number come here, and `hand` hears where they are: it is let go of
    /// unsaid when they don't.
    pub fn carry(&self, id: u32, items: Vec<DragItem>, hand: oneshot::Sender<Brought>) {
        let name = items.first().map(|item| item.name.clone()).unwrap_or_default();
        let offer = Offer { id, purpose: FilePurpose::Dragged, items: items.len() as u32, bytes: 0, name };
        self.queue().dragged = Some(Wanted { offer, since: 0, is_asked: true, place: Some(Place { items, hand }) });
        self.wake.notify_one();
    }

    /// What has this number isn't to come. One that is on the clipboard stays there.
    pub fn cancel(&self, id: u32) {
        let mut queue = self.queue();
        if let Some(offer) = queue.asking.take_if(|asking| asking.id == id) {
            self.say(&queue, &offer, Stage::PutAway);
        } else if let Some(waiting) = queue.waiting.take_if(|waiting| waiting.offer.id == id) {
            self.say(&queue, &waiting.offer, Stage::PutAway);
        } else if queue.dragged.take_if(|dragged| dragged.offer.id == id).is_some() {
            // Nothing was said of it yet.
        } else if let Some(coming) = queue.coming.as_ref().filter(|coming| coming.id == id) {
            becomes(&coming.state, State::Stopped);
        }
    }

    /// Brings what is wanted until the visit is over.
    pub async fn run(self: Arc<Self>, connection: Connection) {
        if let Some(folder) = self.folder.clone() {
            // What was left by a visit that was cut short, and what was kept for long enough.
            drop(spawn_blocking(move || {
                clear(&folder);
                tidy(&folder);
            }));
        }
        loop {
            let next = self.queue().next();
            let Some((mut wanted, state)) = next else {
                self.wake.notified().await;
                continue;
            };
            if wanted.is_asked {
                self.say(&self.queue(), &wanted.offer, Stage::Coming(0));
            }
            let end = match open_file_lane(&connection).await {
                Ok((mut say, mut hear)) => {
                    // Its words are few, and what is typed goes before them.
                    let _ = say.set_priority(-1);
                    let end = self.fetch(&mut wanted, &state, &mut say, &mut hear).await;
                    // What follows is read and left, as cutting the stream off could overtake the last word.
                    tokio::spawn(async move {
                        let _ = say.shutdown().await;
                        let _ = timeout(LAST_READ, tokio::io::copy(&mut hear, &mut tokio::io::sink())).await;
                    });
                    end
                }
                Err(_) => End::NoAnswer,
            };
            info!("What was copied there ended: {end:?}");
            let mut queue = self.queue();
            let is_replaced = queue.coming.take().is_some_and(|coming| coming.is_replaced);
            self.say(&queue, &wanted.offer, if is_replaced { Stage::PutAway } else { Stage::Ended(end) });
            if let Some(offer) = &queue.asking {
                self.say(&queue, offer, Stage::Asking);
            }
        }
    }

    // One fetch on a stream of its own, to its last word.
    async fn fetch(
        &self,
        wanted: &mut Wanted,
        state: &Arc<watch::Sender<State>>,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> End {
        let mut stopped = state.subscribe();
        let (end, word) = tokio::select! {
            ended = self.receive(wanted, state, say, hear) => ended,
            _ = stopped.wait_for(|state| *state == State::Stopped) => failed(FileFailure::Cancelled),
        };
        if let Some(word) = word {
            let _ = send_file(say, &word).await;
        }
        end
    }

    // How it ended, and what is still to be said of it.
    async fn receive(
        &self,
        wanted: &mut Wanted,
        state: &Arc<watch::Sender<State>>,
        say: &mut (impl AsyncWrite + Unpin),
        hear: &mut (impl AsyncRead + Unpin),
    ) -> Ended {
        if send_file(say, &FileMessage::Fetch { id: wanted.offer.id }).await.is_err() {
            return (End::Cut, None);
        }
        let offer = match timeout(ANSWER, next_file(hear)).await {
            Ok(Some(Heard::Message(FileMessage::Offer(offer)))) if wanted.is(&offer) => offer,
            Ok(Some(Heard::Message(FileMessage::Refuse(refusal)))) => return (End::Refused(refusal), None),
            Ok(Some(Heard::Message(FileMessage::Failed(failure)))) => return (End::Failed(failure), None),
            Ok(Some(_)) => return failed(FileFailure::BadEntry),
            Ok(None) => return (End::Cut, None),
            Err(_) => return (End::NoAnswer, None),
        };
        let refused = |end, refusal| (end, Some(FileMessage::Refuse(refusal)));
        let Some(folder) = self.folder.clone() else {
            return refused(End::CantSaveHere, FileRefusal::CantUseFolder);
        };
        let (into, bytes) = (folder.clone(), offer.bytes);
        // Not counted there before.
        wanted.offer.bytes = bytes;
        let placed = spawn_blocking(move || place(&into, bytes));
        let store = match placed.await.unwrap_or(Err(FileRefusal::CantUseFolder)) {
            Ok(store) => store,
            Err(FileRefusal::NoRoom) => return refused(End::NoRoomHere, FileRefusal::NoRoom),
            Err(refusal) => return refused(End::CantSaveHere, refusal),
        };
        if send_file(say, &FileMessage::Accept).await.is_err() {
            return (End::Cut, None);
        }
        let part = Receiving::new(offer, store);
        let came = part.came.clone();
        let telling = async {
            let begins = if wanted.is_asked { Duration::ZERO } else { SHOWN_AFTER };
            let (mut ticks, mut told) = (interval_at(tokio::time::Instant::now() + begins, TELL_EVERY), None);
            loop {
                ticks.tick().await;
                let share = percent(came.load(Ordering::Relaxed), bytes);
                if told < Some(share) {
                    told = Some(share);
                    self.say(&self.queue(), &wanted.offer, Stage::Coming(share));
                }
            }
        };
        let (arrival, part) = tokio::select! {
            arrived = run(part, false, say, hear) => arrived,
            () = telling => return (End::Cut, None),
        };
        match (arrival, part) {
            (Arrival::Saved { name, .. }, Some(part)) => match wanted.place.take() {
                Some(place) => hand_over(part, folder, name, place, state.clone()).await,
                None => self.land(part, folder, name, wanted.since, state).await,
            },
            // It is told already.
            (Arrival::Failed(failure), _) => (End::Failed(failure), None),
            _ => (End::Cut, None),
        }
    }

    // Puts what came whole on the clipboard, unless something was copied here since or it was stopped.
    async fn land(
        &self,
        mut part: Receiving,
        folder: PathBuf,
        name: String,
        since: u64,
        state: &Arc<watch::Sender<State>>,
    ) -> Ended {
        let (here, crossed, state) = (self.here.clone(), self.crossed.clone(), state.clone());
        let landed = spawn_blocking(move || {
            let (copy, kind) = match part.copy(&folder) {
                Ok(Copy::Files(paths)) => (Shareable::Files(Files::new(paths)), ""),
                Ok(Copy::Picture(kind, bytes)) => (Shareable::Picture(bytes), kind),
                Err(failure) => return failed(failure),
            };
            let write = || match &copy {
                Shareable::Files(files) => clipboard::write_files(&addresses(&files.paths)),
                Shareable::Picture(bytes) => clipboard::write(kind, bytes),
                Shareable::Text(_) => false,
            };
            let put = here.put(since, || becomes(&state, State::Landing), write);
            let on = |outcome| Some(FileMessage::Landed { outcome, name });
            match (put, &copy) {
                (Put::Placed, copied) => {
                    let are_files = matches!(copied, Shareable::Files(_));
                    crossed.lock().unwrap_or_else(PoisonError::into_inner).take(&Copied::Goes(copy));
                    // Files stay for as long as they may be on the clipboard.
                    if are_files {
                        part.leave();
                        tidy(&folder);
                    }
                    (End::Copied, on(FileOutcome::OnClipboard))
                }
                (Put::NotWritten, Shareable::Files(files)) => {
                    show_and_keep(files, part, &folder);
                    (End::NotOnClipboard, on(FileOutcome::Shown))
                }
                (Put::Newer, Shareable::Files(files)) if becomes(&state, State::Landing) => {
                    show_and_keep(files, part, &folder);
                    (End::NewerHere, on(FileOutcome::Shown))
                }
                // Said to be cancelled, so that it is offered again.
                (Put::Newer, _) => (End::NewerHere, Some(FileMessage::Failed(FileFailure::Cancelled))),
                (Put::Withdrawn, _) => failed(FileFailure::Cancelled),
                (Put::NotWritten, _) => failed(FileFailure::CouldntWrite),
            }
        });
        landed.await.unwrap_or(failed(FileFailure::CouldntWrite))
    }
}

// Tells whoever waits for what was dragged out where it is, unless it was stopped, and keeps it once it was let go on a
// program: one may ask for it as the drag only passes over it.
async fn hand_over(
    mut part: Receiving,
    folder: PathBuf,
    name: String,
    Place { items, hand }: Place,
    state: Arc<watch::Sender<State>>,
) -> Ended {
    let handed = spawn_blocking(move || {
        let paths = match part.set_apart(&folder) {
            Ok(paths) => paths,
            Err(failure) => return failed(failure),
        };
        let named = |(path, item): (&PathBuf, &DragItem)| path.file_name() == Some(item.name.as_ref());
        if paths.len() != items.len() || !paths.iter().zip(&items).all(named) {
            return failed(FileFailure::BadEntry);
        }
        let (placed, is_placed) = oneshot::channel();
        let is_handed = becomes(&state, State::Landing) && hand.send(Brought { files: paths, placed }).is_ok();
        if !is_handed || is_placed.blocking_recv().is_err() {
            return failed(FileFailure::Cancelled);
        }
        // They stay for whoever takes them, as pasted files do.
        part.leave();
        tidy(&folder);
        (End::Placed, Some(FileMessage::Landed { outcome: FileOutcome::Saved, name }))
    });
    handed.await.unwrap_or(failed(FileFailure::CouldntWrite))
}

// How a fetch ended, and what is still to be said of it to the other computer.
type Ended = (End, Option<FileMessage>);

fn failed(failure: FileFailure) -> Ended {
    (End::Failed(failure), Some(FileMessage::Failed(failure)))
}

fn show_and_keep(files: &Files, part: Receiving, folder: &Path) {
    let shown = files.paths.first().and_then(|path| path.parent()).unwrap_or(folder);
    if let Err(error) = crate::start(Path::new("xdg-open"), &[&shown.to_string_lossy()]) {
        info!("The folder couldn't be shown: {error}");
    }
    part.leave();
    tidy(folder);
}

impl Wanted {
    // Whether what is sent is what was offered, which is all that was agreed to. How much a drag is, is said only now.
    fn is(&self, sent: &FileOffer) -> bool {
        let Offer { purpose, items, bytes, name, .. } = &self.offer;
        let is_as_much = self.place.is_some() || (sent.items, sent.bytes) == (*items, *bytes);
        is_as_much && (sent.purpose, &sent.name) == (*purpose, name)
    }
}

#[cfg(test)]
mod tests {
    use super::super::store::tests::Saved;
    use super::*;
    use crate::wire::{DragItemKind, FileItem};

    fn offer(id: u32, bytes: u64) -> Offer {
        Offer { id, purpose: FilePurpose::PastedFiles, items: 1, bytes, name: "a".to_owned() }
    }

    fn after(let_goes: &[(Duration, u64)], offer: Offer) -> (Choice, Queue) {
        let now = Instant::now() + WITHIN * 2;
        let let_goes = let_goes.iter().map(|(ago, since)| (now - *ago, *since)).collect();
        let mut queue = Queue { let_goes, ..Queue::default() };
        (queue.offered(offer, now), queue)
    }

    #[test]
    fn a_copy_comes_by_itself_once_a_let_go_and_only_up_to_32_mib() {
        let just = (Duration::ZERO, 3);
        let (choice, mut queue) = after(&[just], offer(1, ALONE_MOST));
        assert_eq!(choice, Choice::Bring);
        assert_eq!(queue.offered(offer(2, 1), Instant::now()), Choice::Leave);
        assert_eq!(after(&[just], offer(1, ALONE_MOST + 1)).0, Choice::Ask);
        assert_eq!(after(&[], offer(1, 1)).0, Choice::Leave);
        assert_eq!(after(&[(WITHIN + Duration::from_millis(1), 3)], offer(1, 1)).0, Choice::Leave);
    }

    #[test]
    fn a_picture_too_large_to_hold_is_never_brought() {
        let picture = |bytes| Offer { purpose: FilePurpose::PastedPicture, ..offer(1, bytes) };
        assert_eq!(after(&[(Duration::ZERO, 0)], picture(PICTURE_MOST + 1)).0, Choice::TooBig);
        assert_eq!(after(&[(Duration::ZERO, 0)], picture(PICTURE_MOST)).0, Choice::Ask);
    }

    #[test]
    fn it_asks_when_something_was_copied_here_between_two_let_goes_it_may_answer() {
        let earlier = |since| (Duration::from_secs(5), since);
        assert_eq!(after(&[earlier(2), (Duration::ZERO, 3)], offer(1, 1)).0, Choice::Ask);
        assert_eq!(after(&[earlier(3), (Duration::ZERO, 3)], offer(1, 1)).0, Choice::Bring);
    }

    #[test]
    fn a_newer_copy_stops_one_that_comes_by_itself_and_never_one_that_was_asked_for() {
        let (_, mut queue) = after(&[(Duration::ZERO, 0)], offer(1, 1));
        let (_, state) = queue.next().unwrap();
        queue.replace();
        assert!(*state.borrow() == State::Stopped && queue.coming.as_ref().is_some_and(|coming| coming.is_replaced));

        let (_, mut queue) = after(&[(Duration::ZERO, 0)], offer(1, ALONE_MOST + 1));
        assert!(!queue.bring(2, 0) && queue.bring(1, 0));
        let (_, state) = queue.next().unwrap();
        queue.replace();
        assert!(*state.borrow() == State::Coming);
    }

    #[test]
    fn what_is_stopped_never_gets_the_clipboard_and_what_has_it_isnt_stopped() {
        let state = watch::Sender::default();
        assert!(becomes(&state, State::Stopped) && !becomes(&state, State::Landing));
        let state = watch::Sender::default();
        assert!(becomes(&state, State::Landing) && !becomes(&state, State::Stopped));
    }

    #[tokio::test]
    async fn nothing_but_what_was_offered_is_taken() {
        let saved = Saved::new();
        let brings = Brings::new(Arc::default(), Arc::default(), Some(saved.0.join("pasted")), |_| {});
        let (mut say, mut asked) = tokio::io::duplex(1 << 16);
        let (mut answer, mut hear) = tokio::io::duplex(1 << 16);
        let sent = FileOffer {
            purpose: FilePurpose::PastedFiles,
            x: 0,
            y: 0,
            items: 1,
            bytes: 2,
            name: "a".to_owned(),
        };
        send_file(&mut answer, &FileMessage::Offer(sent)).await.unwrap();
        let mut wanted = Wanted { offer: offer(7, 1), since: 0, is_asked: false, place: None };
        let end = brings.fetch(&mut wanted, &Arc::default(), &mut say, &mut hear).await;
        assert_eq!(end, End::Failed(FileFailure::BadEntry));
        assert!(matches!(next_file(&mut asked).await, Some(Heard::Message(FileMessage::Fetch { id: 7 }))));
        let word = next_file(&mut asked).await;
        assert!(matches!(word, Some(Heard::Message(FileMessage::Failed(FileFailure::BadEntry)))));
        assert!(!saved.0.join("pasted").exists());
    }

    #[tokio::test]
    async fn what_is_dragged_here_is_handed_over_as_it_was_offered_and_stays_once_it_is_let_go_on_a_program() {
        let right = &["a", "b"][..];
        for (offered, is_placed, end) in [
            (right, true, End::Placed),
            (right, false, End::Failed(FileFailure::Cancelled)),
            (&["a"], true, End::Failed(FileFailure::BadEntry)),
            (&["a", "c"], true, End::Failed(FileFailure::BadEntry)),
        ] {
            let saved = Saved::new();
            let folder = saved.0.join("pasted");
            let brings = Brings::new(Arc::default(), Arc::default(), Some(folder), |_| {});
            let items = offered.iter().map(|name| DragItem { kind: DragItemKind::File, name: (*name).to_owned() });
            let (hand, handed) = oneshot::channel();
            brings.carry(7, items.collect(), hand);
            let (mut wanted, state) = brings.queue().next().unwrap();
            let (mut say, mut asked) = tokio::io::duplex(1 << 16);
            let (mut answer, mut hear) = tokio::io::duplex(1 << 16);
            let (purpose, name) = (FilePurpose::Dragged, "a".to_owned());
            let sent = FileOffer { purpose, x: 0, y: 0, items: 2, bytes: 0, name };
            let file = |name: &str| FileMessage::Entry {
                path: vec![name.to_owned()],
                changed: 0,
                item: FileItem::File { size: 0, runs: false },
            };
            for message in [FileMessage::Offer(sent), file("a"), file("b"), FileMessage::Done] {
                send_file(&mut answer, &message).await.unwrap();
            }
            let place = async {
                let here = handed.await.ok()?;
                assert!(here.files.iter().all(|file| file.exists()));
                if is_placed {
                    here.placed.send(()).unwrap();
                }
                Some(here.files)
            };
            let fetching = async {
                let ended = brings.fetch(&mut wanted, &state, &mut say, &mut hear).await;
                drop(wanted);
                ended
            };
            let (ended, files) = tokio::join!(fetching, place);
            assert_eq!(ended, end);
            assert_eq!(files.is_some(), offered == right);
            let is_kept = files.is_some_and(|files| files.iter().all(|file| file.exists()));
            assert_eq!(is_kept, end == End::Placed);
            next_file(&mut asked).await;
        }
    }

    #[tokio::test]
    async fn a_copy_that_is_stopped_leaves_nothing_here() {
        let saved = Saved::new();
        let brings = Brings::new(Arc::default(), Arc::default(), Some(saved.0.join("pasted")), |_| {});
        let (mut say, mut asked) = tokio::io::duplex(1 << 16);
        let (mut answer, mut hear) = tokio::io::duplex(1 << 16);
        let state = Arc::default();
        let mut wanted = Wanted { offer: offer(7, 5), since: 0, is_asked: true, place: None };
        let there = async {
            next_file(&mut asked).await;
            let (purpose, name) = (FilePurpose::PastedFiles, "a".to_owned());
            let sent = FileOffer { purpose, x: 0, y: 0, items: 1, bytes: 5, name };
            send_file(&mut answer, &FileMessage::Offer(sent)).await.unwrap();
            assert!(matches!(next_file(&mut asked).await, Some(Heard::Message(FileMessage::Accept))));
            becomes(&state, State::Stopped);
            next_file(&mut asked).await
        };
        let (end, word) = tokio::join!(brings.fetch(&mut wanted, &state, &mut say, &mut hear), there);
        assert_eq!(end, End::Failed(FileFailure::Cancelled));
        assert!(matches!(word, Some(Heard::Message(FileMessage::Failed(FileFailure::Cancelled)))));
        // Removed on a thread of its own.
        for _ in 0..200 {
            if std::fs::read_dir(saved.0.join("pasted")).unwrap().next().is_none() {
                return;
            }
            tokio::time::sleep(Duration::from_millis(5)).await;
        }
        panic!("something was left");
    }
}
