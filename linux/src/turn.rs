//! Whose turn it is at this computer's screen, keyboard and pointer: a session's threads begin once those of the
//! sessions before it have ended.

use std::collections::BTreeSet;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Condvar, Mutex, PoisonError};
use std::time::Duration;
use tracing::warn;

// How long a session's threads wait for those before them, which end within a frame unless one is stuck or still
// typing a long text. Not measured: past it, a session that starts beside another is better than none.
const LIMIT: Duration = Duration::from_secs(2);

/// The sessions whose threads haven't all ended.
#[derive(Default)]
pub struct Turns {
    running: Mutex<BTreeSet<u64>>,
    ended: Condvar,
    // The last session stopped: it and those before it post nothing more.
    stopped: AtomicU64,
}

impl Turns {
    /// Stops a session, and those before it: one whose viewer came back may still be typing a long text.
    pub fn stop(&self, session: u64) {
        self.stopped.fetch_max(session, Ordering::Relaxed);
    }
}

/// One session's turn, shared by its threads: over once each has let go of it.
pub struct Turn {
    turns: Arc<Turns>,
    session: u64,
}

impl Turn {
    /// The turn after every session with a lower number.
    pub fn after(turns: &Arc<Turns>, session: u64) -> Arc<Self> {
        turns.running.lock().unwrap_or_else(PoisonError::into_inner).insert(session);
        Arc::new(Self { turns: turns.clone(), session })
    }

    pub fn is_stopped(&self) -> bool {
        self.turns.stopped.load(Ordering::Relaxed) >= self.session
    }

    /// Blocks the thread that is to use the screen or the keyboard until the sessions before have let go of them, for
    /// `LIMIT` at most.
    pub fn wait(&self) {
        self.wait_for(LIMIT);
    }

    fn wait_for(&self, limit: Duration) {
        let running = self.turns.running.lock().unwrap_or_else(PoisonError::into_inner);
        let earlier = |running: &mut BTreeSet<u64>| running.first().is_some_and(|first| *first < self.session);
        let waited = self.turns.ended.wait_timeout_while(running, limit, earlier);
        if waited.unwrap_or_else(PoisonError::into_inner).1.timed_out() {
            warn!("The session before is slow to let go of the screen or the keyboard: this one starts beside it");
        }
    }
}

impl Drop for Turn {
    fn drop(&mut self) {
        self.turns.running.lock().unwrap_or_else(PoisonError::into_inner).remove(&self.session);
        self.turns.ended.notify_all();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::mpsc::channel;
    use std::thread;

    #[test]
    fn a_session_starts_once_every_thread_of_those_before_has_ended() {
        let turns = Arc::new(Turns::default());
        let (first, second) = (Turn::after(&turns, 1), Turn::after(&turns, 2));
        let third = Turn::after(&turns, 3);
        let (say, began) = channel();
        let waiting = thread::spawn(move || {
            third.wait_for(Duration::from_secs(60));
            say.send(()).unwrap();
        });
        // The second gave up waiting for the first and has ended: the first still counts.
        drop(second);
        assert!(began.recv_timeout(Duration::from_millis(50)).is_err());
        drop(first);
        began.recv().unwrap();
        waiting.join().unwrap();
    }

    #[test]
    fn a_session_starts_beside_one_that_is_stuck() {
        let turns = Arc::new(Turns::default());
        let _stuck = Turn::after(&turns, 1);
        Turn::after(&turns, 2).wait_for(Duration::from_millis(10));
    }

    #[test]
    fn stopping_a_session_stops_those_before_it_and_none_after() {
        let turns = Arc::new(Turns::default());
        let sessions: Vec<Arc<Turn>> = (1..=3).map(|session| Turn::after(&turns, session)).collect();
        turns.stop(2);
        assert_eq!(sessions.iter().map(|turn| turn.is_stopped()).collect::<Vec<_>>(), [true, true, false]);
    }
}
