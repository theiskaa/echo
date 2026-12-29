//! What this computer sends to the one that is open: `Transfers`. One goes at a time, in the order they were asked
//! for, each on a stream of its own.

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
use tokio::time::interval;

// How often the card is told how far it is.
pub(super) const TELL_EVERY: Duration = Duration::from_millis(100);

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
    what: What,
    ended: Box<dyn FnOnce(&End) + Send>,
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
            while let Some(job) = waiting.recv().await {
                let mut report = job.what.report();
                tell(report.clone());
                let turn = (job.number, job.is_paste);
                let end = run(job.what, turn, &connection, &pacing, &runs.stops, &mut report, &tell).await;
                (job.ended)(&end);
                report.stage = Stage::Ended(end);
                tell(report);
                runs.over.send_replace(job.number);
            }
        };
        (transfers, running)
    }

    /// Sends it after what is on its way. `ended` hears how it ended.
    pub fn send(&self, what: What, ended: impl FnOnce(&End) + Send + 'static) {
        let number = self.asked.fetch_add(1, Ordering::Relaxed) + 1;
        let is_paste = !matches!(what, What::Dropped { .. });
        if is_paste {
            self.last_paste.store(number, Ordering::Relaxed);
        }
        let _ = self.jobs.send(Job { number, is_paste, what, ended: Box::new(ended) });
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
    pacing: &Pacing,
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

    #[test]
    fn stopping_pastes_spares_drops_and_what_comes_after() {
        let stops = Stops { pastes: 2, alone: 5 };
        assert_eq!([1, 2, 3, 5].map(|number| stops.stops((number, true))), [true, true, false, true]);
        // What was dropped goes on as control stops, and can still be stopped by itself.
        assert_eq!([1, 2, 3, 5].map(|number| stops.stops((number, false))), [false, false, false, true]);
    }
}
