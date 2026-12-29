//! What this computer sends to the one that is open: `Transfers`. One goes at a time, in the order they were asked
//! for, each on a stream of its own.

use super::send::{End, Offered, Pacing, send};
use super::walk::{PICTURE, Unsendable, Walk, shown};
use crate::clipboard::Files;
use crate::transport::open_file_lane;
use crate::wire::{FileFailure, FilePurpose, FileRefusal};
use quinn::Connection;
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
}

/// Where a transfer has got to.
#[derive(Clone, Debug, PartialEq)]
pub struct Report {
    /// The first of it, how many there are, and the bytes of them all once they are counted.
    pub name: String,
    pub count: usize,
    pub is_picture: bool,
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
    what: What,
    ended: Box<dyn FnOnce(&End) + Send>,
}

// The transfers stopped: every one up to a number, and one alone.
#[derive(Clone, Copy, Default)]
struct Stops {
    up_to: u64,
    alone: u64,
}

impl Stops {
    fn stops(self, number: u64) -> bool {
        number <= self.up_to || number == self.alone
    }
}

pub struct Transfers {
    jobs: mpsc::UnboundedSender<Job>,
    stops: watch::Sender<Stops>,
    /// How many were asked for, and how many of them are over.
    asked: AtomicU64,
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
        let transfers = Arc::new(Self { jobs, stops, asked: AtomicU64::new(0), over });
        let runs = transfers.clone();
        let running = async move {
            while let Some(job) = waiting.recv().await {
                let mut report = job.what.report();
                tell(report.clone());
                let end = run(job.what, job.number, &connection, &pacing, &runs.stops, &mut report, &tell).await;
                (job.ended)(&end);
                report.stage = Stage::Ended(end);
                tell(report);
                runs.over.send_replace(job.number);
            }
        };
        (transfers, running)
    }

    /// Sends it after what is on its way. `ended` hears how it ended.
    pub fn paste(&self, what: What, ended: impl FnOnce(&End) + Send + 'static) {
        let number = self.asked.fetch_add(1, Ordering::Relaxed) + 1;
        let _ = self.jobs.send(Job { number, what, ended: Box::new(ended) });
    }

    /// Stops the one on its way.
    pub fn cancel(&self) {
        if self.is_idle() {
            return;
        }
        let now = *self.over.borrow() + 1;
        self.stops.send_modify(|stops| stops.alone = now);
    }

    /// Stops every one asked for so far.
    pub fn cancel_all(&self) {
        let last = self.asked.load(Ordering::Relaxed);
        self.stops.send_modify(|stops| stops.up_to = last);
    }

    pub fn is_idle(&self) -> bool {
        *self.over.borrow() == self.asked.load(Ordering::Relaxed)
    }

    /// Waits until nothing is on its way.
    pub async fn idle(&self) {
        // It lasts as long as this.
        let _ = self.over.subscribe().wait_for(|over| *over == self.asked.load(Ordering::Relaxed)).await;
    }
}

impl What {
    fn report(&self) -> Report {
        let (name, count, is_picture) = match self {
            Self::Files(files) => (files.paths.first().map(|path| shown(path)), files.paths.len(), false),
            Self::Picture(_) => (Some(PICTURE.to_owned()), 1, true),
        };
        Report { name: name.unwrap_or_default(), count, is_picture, bytes: 0, stage: Stage::Going(0) }
    }
}

async fn run(
    what: What,
    number: u64,
    connection: &Connection,
    pacing: &Pacing,
    stops: &watch::Sender<Stops>,
    report: &mut Report,
    tell: &(impl Fn(Report) + Sync),
) -> End {
    let looks = stops.subscribe();
    let looked = spawn_blocking(move || match what {
        What::Files(files) => {
            let walk = Walk::new(&files.paths, || looks.borrow().stops(number))?;
            Ok(Offered { purpose: FilePurpose::PastedFiles, walk })
        }
        What::Picture(png) => Ok(Offered { purpose: FilePurpose::PastedPicture, walk: Walk::picture(png) }),
    });
    let mut stopping = stops.subscribe();
    // A disk that no longer answers is left waiting.
    let looked = tokio::select! {
        looked = looked => looked,
        _ = stopping.wait_for(|stops| stops.stops(number)) => return End::Failed(FileFailure::Cancelled),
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
    if stopping.borrow().stops(number) {
        return End::Failed(FileFailure::Cancelled);
    }
    let Ok((mut say, mut hear)) = open_file_lane(connection).await else { return End::NotOpened };
    // Behind the picture and the input.
    let _ = say.set_priority(-1);
    let stopped = async {
        let _ = stopping.wait_for(|stops| stops.stops(number)).await;
    };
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
    tokio::select! {
        end = send(&offered, pacing, &gone, stopped, &mut say, &mut hear) => end,
        () = telling => End::Cut,
    }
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
            Self::Cut | Self::NotOpened => true,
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
    fn stopping_all_spares_what_comes_after() {
        let stops = Stops { up_to: 2, alone: 5 };
        assert_eq!([1, 2, 3, 4, 5, 6].map(|number| stops.stops(number)), [true, true, false, false, true, false]);
    }
}
