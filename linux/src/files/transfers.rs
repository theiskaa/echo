//! What this computer sends to the one that is open: `Transfers`. One goes at a time, in the order they were asked
//! for, each on a stream of its own. A paste that goes with the input takes its turn among them.

use super::send::{End, Offered, Pacing, send};
use super::walk::{PICTURE, Unsendable, Walk, shown};
use crate::clipboard::Files;
use crate::transport::open_file_lane;
use crate::wire::{FileFailure, FilePurpose, FileRefusal};
use quinn::Connection;
use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Duration;
use tokio::sync::{mpsc, watch};
use tokio::task::spawn_blocking;
use tokio::time::{interval, sleep};

// How often the card is told how far it is.
pub(super) const TELL_EVERY: Duration = Duration::from_millis(100);

// How long the program there has to read what was pasted before the next paste takes its place on the clipboard. In
// sway one that followed 8 ms later was once read in its stead. GTK 3, GTK 4, Nautilus and foot asked for it 8.5 ms
// after the key at most, in 336 pastes, half of them within 1.1.
const READS: Duration = Duration::from_millis(100);

/// What is sent.
pub enum What {
    Files(Files),
    /// A PNG.
    Picture(Vec<u8>),
    /// Let go on the picture, so far across it and down it.
    Dropped { paths: Vec<PathBuf>, at: (u16, u16), aim: Aim },
}

/// Keeps the display a drop was let go on shown, when given true, or lets another be shown again. How the drop ends
/// when it can't go there any more.
pub type Aim = Box<dyn Fn(bool) -> Result<(), End> + Send + Sync>;

/// Where a transfer has got to.
#[derive(Clone, Debug, PartialEq)]
pub struct Report {
    /// The first of it, how many there are, and the bytes of them all once they are counted.
    pub name: String,
    pub count: usize,
    pub purpose: FilePurpose,
    pub bytes: u64,
    pub stage: Stage,
}

#[derive(Clone, Debug, PartialEq)]
pub enum Stage {
    /// How much of it went, of 100.
    Going(u8),
    Ended(End),
}

struct Job {
    number: u64,
    is_paste: bool,
    work: Work,
}

enum Work {
    Send(What, Box<dyn FnOnce(&End) + Send>),
    Then(Box<dyn FnOnce(Before) -> bool + Send>),
}

/// What became of the pastes before one that waited for them.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Before {
    /// The last of them got there, or may have.
    Pasted,
    Failed,
    /// Every paste was stopped, this one with them.
    Stopped,
}

impl Before {
    fn of(end: &End) -> Self {
        if matches!(end, End::Landed(..) | End::Unanswered) { Self::Pasted } else { Self::Failed }
    }

    /// Whether a paste that waited goes. One of nothing new pastes what those before it left on the other computer, and
    /// would paste something older where they failed.
    pub fn lets(self, is_new: bool) -> bool {
        match self {
            Self::Pasted => true,
            Self::Failed => is_new,
            Self::Stopped => false,
        }
    }
}

// A transfer's number, and whether it is a paste.
type Turn = (u64, bool);

// The transfers stopped: every paste up to a number, and one alone.
#[derive(Clone, Copy, Default)]
struct Stops {
    pastes: u64,
    alone: u64,
}

impl Stops {
    fn stops(self, (number, is_paste): Turn) -> bool {
        is_paste && number <= self.pastes || number == self.alone
    }
}

pub struct Transfers {
    jobs: mpsc::UnboundedSender<Job>,
    stops: watch::Sender<Stops>,
    /// How many were asked for, the last of them that is a paste, and how many are over.
    asked: AtomicU64,
    last_paste: AtomicU64,
    over: watch::Sender<u64>,
}

impl Transfers {
    /// The transfers of one visit, and what sends them until the visit is over. `tell` hears how each goes.
    pub fn new(
        connection: Connection,
        pacing: Arc<Pacing>,
        tell: impl Fn(Report) + Send + Sync + 'static,
    ) -> (Arc<Self>, impl Future<Output = ()> + Send) {
        let (jobs, mut waiting) = mpsc::unbounded_channel::<Job>();
        let (stops, over) = (watch::Sender::default(), watch::Sender::default());
        let transfers = Arc::new(Self { jobs, stops, asked: AtomicU64::new(0), last_paste: AtomicU64::new(0), over });
        let runs = transfers.clone();
        let running = async move {
            let mut before = Before::Pasted;
            while let Some(job) = waiting.recv().await {
                let turn = (job.number, job.is_paste);
                match job.work {
                    Work::Then(goes) => before = runs.take_turn(turn, before, goes).await,
                    Work::Send(what, ended) => {
                        let mut report = what.report();
                        tell(report.clone());
                        let end = run(what, turn, &connection, &pacing, &runs.stops, &mut report, &tell).await;
                        ended(&end);
                        if job.is_paste {
                            before = Before::of(&end);
                        }
                        report.stage = Stage::Ended(end);
                        tell(report);
                    }
                }
                runs.over.send_replace(job.number);
            }
        };
        (transfers, running)
    }

    /// Ones that nothing sends, for a test.
    #[cfg(test)]
    pub fn idle() -> Self {
        let (stops, asked, last_paste, over) = Default::default();
        Self { jobs: mpsc::unbounded_channel().0, stops, asked, last_paste, over }
    }

    /// Sends it after what is on its way. `ended` hears how it ended.
    pub fn send(&self, what: What, ended: impl FnOnce(&End) + Send + 'static) {
        self.ask(!matches!(what, What::Dropped { .. }), Work::Send(what, Box::new(ended)));
    }

    /// Runs `goes` as a paste of its own, once what is on its way is over. It says whether it went, and mustn't take
    /// long.
    pub fn then(&self, goes: impl FnOnce(Before) -> bool + Send + 'static) {
        self.ask(true, Work::Then(Box::new(goes)));
    }

    fn ask(&self, is_paste: bool, work: Work) {
        let number = self.asked.fetch_add(1, Ordering::Relaxed) + 1;
        if is_paste {
            self.last_paste.store(number, Ordering::Relaxed);
        }
        let _ = self.jobs.send(Job { number, is_paste, work });
    }

    // What a paste that waited is for the one after it.
    async fn take_turn(&self, turn: Turn, before: Before, goes: impl FnOnce(Before) -> bool) -> Before {
        // One that failed left nothing to read.
        if before == Before::Pasted {
            sleep(READS).await;
        }
        // Held while it goes, so that a paste is stopped before it or not at all: none goes after a let go.
        let stops = self.stops.borrow();
        if goes(if stops.stops(turn) { Before::Stopped } else { before }) { Before::Pasted } else { before }
    }

    /// Stops the one on its way.
    pub fn cancel(&self) {
        let now = *self.over.borrow() + 1;
        if now > self.asked.load(Ordering::Relaxed) {
            return;
        }
        self.stops.send_modify(|stops| stops.alone = now);
    }

    /// Stops every paste asked for so far. What was dropped goes on.
    pub fn cancel_pastes(&self) {
        let last = self.last_paste.load(Ordering::Relaxed);
        self.stops.send_modify(|stops| stops.pastes = last);
    }

    pub fn has_pastes(&self) -> bool {
        *self.over.borrow() < self.last_paste.load(Ordering::Relaxed)
    }

    /// Waits until no paste is on its way.
    pub async fn pasted(&self) {
        // It lasts as long as this.
        let _ = self.over.subscribe().wait_for(|over| *over >= self.last_paste.load(Ordering::Relaxed)).await;
    }
}

impl What {
    fn report(&self) -> Report {
        let first = |paths: &[PathBuf]| paths.first().map(|path| shown(path)).unwrap_or_default();
        let (name, count, purpose) = match self {
            Self::Files(files) => (first(&files.paths), files.paths.len(), FilePurpose::PastedFiles),
            Self::Picture(_) => (PICTURE.to_owned(), 1, FilePurpose::PastedPicture),
            Self::Dropped { paths, .. } => (first(paths), paths.len(), FilePurpose::Dropped),
        };
        Report { name, count, purpose, bytes: 0, stage: Stage::Going(0) }
    }
}

async fn run(
    what: What,
    turn: Turn,
    connection: &Connection,
    pacing: &Arc<Pacing>,
    stops: &watch::Sender<Stops>,
    report: &mut Report,
    tell: &(impl Fn(Report) + Sync),
) -> End {
    let looks = stops.subscribe();
    let purpose = report.purpose;
    let (paths, at, aim) = match what {
        What::Files(files) => (Ok(files.paths), (0, 0), None),
        What::Picture(png) => (Err(png), (0, 0), None),
        What::Dropped { paths, at, aim } => (Ok(paths), at, Some(aim)),
    };
    let looked = spawn_blocking(move || {
        let walk = match paths {
            Ok(paths) => Walk::new(&paths, || looks.borrow().stops(turn))?,
            Err(png) => Walk::picture(png),
        };
        Ok(Offered { purpose, at, walk })
    });
    let mut stopping = stops.subscribe();
    // A disk that no longer answers is left waiting.
    let looked = tokio::select! {
        looked = looked => looked,
        _ = stopping.wait_for(|stops| stops.stops(turn)) => return End::Failed(FileFailure::Cancelled),
    };
    let offered = match looked {
        Ok(Ok(offered)) => Arc::new(offered),
        Ok(Err(Unsendable::Stopped)) => return End::Failed(FileFailure::Cancelled),
        Ok(Err(Unsendable::TooMany)) => return End::Refused(FileRefusal::TooManyItems),
        Ok(Err(Unsendable::Unreadable(name))) => {
            report.name = name;
            return End::Failed(FileFailure::CouldntRead);
        }
        Err(_) => return End::Failed(FileFailure::CouldntRead),
    };
    report.bytes = offered.walk.bytes;
    if stopping.borrow().stops(turn) {
        return End::Failed(FileFailure::Cancelled);
    }
    let Ok((mut say, mut hear)) = open_file_lane(connection).await else { return End::NotOpened };
    // Behind the picture and the input.
    let _ = say.set_priority(-1);
    let stopped = async {
        let _ = stopping.wait_for(|stops| stops.stops(turn)).await;
    };
    // The place is on that display, which is held until the other computer has read what is under it.
    let hold = |holds| aim.as_ref().map_or(Ok(()), |aim| aim(holds));
    if let Err(end) = hold(true) {
        return end;
    }
    let answered = || drop(hold(false));
    let gone = AtomicU64::new(0);
    let telling = async {
        let mut ticks = interval(TELL_EVERY);
        loop {
            ticks.tick().await;
            let share = percent(gone.load(Ordering::Relaxed), report.bytes);
            if report.stage != Stage::Going(share) {
                report.stage = Stage::Going(share);
                tell(report.clone());
            }
        }
    };
    let end = tokio::select! {
        end = send(&offered, false, pacing, &gone, answered, stopped, &mut say, &mut hear) => end,
        () = telling => End::Cut,
    };
    // One that never got as far as an answer.
    answered();
    end
}

pub(super) fn percent(gone: u64, of: u64) -> u8 {
    // Never more than 100, and all of nothing.
    (u128::from(gone.min(of)) * 100).checked_div(u128::from(of)).unwrap_or(100) as u8
}

impl End {
    /// Whether what was copied for a paste that ended so goes again with the next ⌘V: `FileEnd.pastesAgain`. One that
    /// may have been pasted never does, nor one that would only fail again and hold back every ⌘V.
    pub fn pastes_again(&self) -> bool {
        match self {
            Self::Landed(..) | Self::Unanswered => false,
            Self::Refused(refusal) => {
                matches!(refusal, FileRefusal::NotAllowed | FileRefusal::Locked | FileRefusal::Gone)
            }
            Self::Failed(failure) => matches!(failure, FileFailure::Cancelled | FileFailure::CouldntWrite),
            Self::Cut | Self::NotOpened | Self::DisplayChanged | Self::NotControlled => true,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_share_is_whole_only_once_all_of_it_went() {
        for ((gone, of), share) in [((0, 0), 100), ((0, 5), 0), ((999, 1000), 99), ((5, 5), 100), ((9, 5), 100)] {
            assert_eq!(percent(gone, of), share);
        }
        assert_eq!(percent(u64::MAX - 1, u64::MAX), 99);
    }

    #[tokio::test(start_paused = true)]
    async fn a_paste_that_waited_leaves_the_one_before_it_time_to_be_read() {
        let (transfers, began) = (Transfers::idle(), tokio::time::Instant::now());
        transfers.then(|_| true);
        transfers.then(|_| true);
        assert!(transfers.has_pastes());
        // One that went is what the next pastes again, though the files before both failed.
        for (before, waited) in [(Before::Failed, Duration::ZERO), (Before::Pasted, READS)] {
            let turn = transfers.take_turn((1, true), before, |heard| {
                assert_eq!((heard, began.elapsed()), (before, waited));
                true
            });
            assert_eq!(turn.await, Before::Pasted);
        }
        // Control stops as the next waits.
        let next = transfers.take_turn((2, true), Before::Pasted, |before| {
            assert_eq!(before, Before::Stopped);
            false
        });
        let (next, ()) = tokio::join!(next, async { transfers.cancel_pastes() });
        assert_eq!(next, Before::Pasted);
        let after = transfers.take_turn((2, true), Before::Failed, |before| before != Before::Stopped);
        assert_eq!(after.await, Before::Failed);
        transfers.over.send_replace(2);
        assert!(!transfers.has_pastes());
    }

    #[test]
    fn what_became_of_a_paste_says_what_the_next_may_do() {
        let (cancelled, unreadable) = (End::Failed(FileFailure::Cancelled), End::Failed(FileFailure::CouldntRead));
        let landed = End::Landed(crate::wire::FileOutcome::OnClipboard, "a".to_owned());
        // Whether what waits behind it pastes that again, and whether the next ⌘V sends it again.
        for (end, lets, again) in [
            (landed, true, false),
            (End::Unanswered, true, false),
            (End::Cut, false, true),
            (cancelled, false, true),
            (unreadable, false, false),
            (End::Refused(FileRefusal::Locked), false, true),
            (End::Refused(FileRefusal::NoRoom), false, false),
        ] {
            assert_eq!((Before::of(&end).lets(false), end.pastes_again()), (lets, again), "{end:?}");
            // Something new goes in any case.
            assert!(Before::of(&end).lets(true));
        }
        assert!(!Before::Stopped.lets(true));
    }

    #[test]
    fn stopping_what_is_on_its_way_spares_what_waits() {
        let transfers = Transfers::idle();
        // Nothing is on its way, and nothing after it is stopped.
        transfers.cancel();
        (0..3).for_each(|_| transfers.send(What::Picture(Vec::new()), |_| ()));
        let stopped = || [1, 2, 3].map(|number| transfers.stops.borrow().stops((number, true)));
        assert_eq!(stopped(), [false; 3]);
        transfers.over.send_replace(1);
        transfers.cancel();
        assert_eq!(stopped(), [false, true, false]);
    }

    #[test]
    fn stopping_pastes_spares_drops_and_what_comes_after() {
        let stops = Stops { pastes: 2, alone: 5 };
        assert_eq!([1, 2, 3, 5].map(|number| stops.stops((number, true))), [true, true, false, true]);
        // What was dropped goes on as control stops, and can still be stopped by itself.
        assert_eq!([1, 2, 3, 5].map(|number| stops.stops((number, false))), [false, false, false, true]);
    }
}
