//! The pictures that wait to be decoded, and what is done when more come than this computer decodes: as a Mac does it
//! (`FrameBacklog` and `KeyFrameTries` in `Sources/EchoViewer/Session`), with its numbers.

use std::collections::VecDeque;
use std::sync::{Condvar, Mutex, PoisonError};
use std::time::Duration;

/// Pictures behind one that make a backlog: a stall's, not a pair the network delivered together.
const BACKLOG: usize = 2;
/// The longest the picture goes undrawn while pictures keep coming.
const LONGEST_UNDRAWN: Duration = Duration::from_millis(100);
/// So many waiting say the decoder can't keep up: half a second of them at sixty a second.
const DEEP: usize = 30;
/// So many waiting say it has stopped: what comes then, until a key frame, isn't kept.
const MOST: usize = 120;
/// Key frames of one stream that may fail before its picture is given up.
const ATTEMPTS: u32 = 5;

/// Whether a picture is drawn: not while two or more newer ones wait, unless none was drawn for a while. It is
/// decoded either way, as the next is made from it.
pub fn draws(behind: usize, undrawn: Option<Duration>) -> bool {
    behind < BACKLOG || undrawn.is_none_or(|time| time >= LONGEST_UNDRAWN)
}

/// Whether so many wait that a key frame is to be asked for in their place.
pub fn overruns(waiting: usize) -> bool {
    waiting >= DEEP
}

struct Waiting<T> {
    frames: VecDeque<T>,
    leaving_out: bool,
    over: bool,
}

/// The pictures between the network and the decoder, in the order they came. A key frame takes the place of all that
/// wait, so a decoder that fell behind catches up at once.
pub struct Backlog<T> {
    waiting: Mutex<Waiting<T>>,
    came: Condvar,
}

impl<T> Backlog<T> {
    pub fn new() -> Self {
        let waiting = Waiting { frames: VecDeque::new(), leaving_out: false, over: false };
        Self { waiting: Mutex::new(waiting), came: Condvar::new() }
    }

    /// Takes a picture that arrived, or leaves it out where the decoder has stopped. Whether a key frame is to be asked
    /// for: once, as the first is left out.
    pub fn put(&self, frame: T, is_key: bool) -> bool {
        let mut waiting = self.waiting.lock().unwrap_or_else(PoisonError::into_inner);
        if is_key {
            waiting.frames.clear();
            waiting.leaving_out = false;
        } else if waiting.leaving_out || waiting.frames.len() >= MOST {
            return !std::mem::replace(&mut waiting.leaving_out, true);
        }
        waiting.frames.push_back(frame);
        drop(waiting);
        self.came.notify_one();
        false
    }

    /// The next picture and how many wait behind it, once there is one; none once it is over.
    pub fn next(&self) -> Option<(T, usize)> {
        let mut waiting = self.waiting.lock().unwrap_or_else(PoisonError::into_inner);
        loop {
            if waiting.over {
                return None;
            }
            if let Some(frame) = waiting.frames.pop_front() {
                return Some((frame, waiting.frames.len()));
            }
            waiting = self.came.wait(waiting).unwrap_or_else(PoisonError::into_inner);
        }
    }

    /// Nothing more is decoded.
    pub fn end(&self) {
        self.waiting.lock().unwrap_or_else(PoisonError::into_inner).over = true;
        self.came.notify_all();
    }
}

/// What follows a picture that didn't decode.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Step {
    /// A key frame was asked for already.
    Wait,
    Ask,
    GiveUp,
}

/// When a picture that didn't decode asks for a key frame: once, and again each time the key frame that came fails
/// too, until so many of one stream did that this computer can't decode it.
#[derive(Default)]
pub struct Tries {
    awaiting: bool,
    failed: u32,
    generation: Option<u32>,
}

impl Tries {
    /// A picture of a stream came; a new stream starts afresh.
    pub fn arrived(&mut self, generation: u32) {
        if self.generation != Some(generation) {
            *self = Self { generation: Some(generation), ..Self::default() };
        }
    }

    /// Whether a picture can be drawn: only a key frame, once one before it failed.
    pub fn draws(&self, is_key: bool) -> bool {
        !self.awaiting || is_key
    }

    pub fn decoded(&mut self, is_key: bool) {
        if is_key {
            (self.awaiting, self.failed) = (false, 0);
        }
    }

    pub fn failed(&mut self, is_key: bool) -> Step {
        if self.awaiting && !is_key {
            return Step::Wait;
        }
        self.failed += u32::from(is_key);
        self.awaiting = true;
        if self.failed < ATTEMPTS { Step::Ask } else { Step::GiveUp }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_burst_is_drawn_at_its_end_and_a_backlog_now_and_then() {
        assert!(draws(1, Some(Duration::ZERO)));
        assert!(!draws(2, Some(Duration::from_millis(99))));
        assert!(draws(60, Some(Duration::from_millis(100))));
        assert!(draws(60, None));
    }

    #[test]
    fn a_key_frame_takes_the_place_of_all_that_wait() {
        let backlog = Backlog::new();
        for frame in 0..5 {
            backlog.put(frame, false);
        }
        assert_eq!(backlog.next(), Some((0, 4)));
        backlog.put(5, true);
        backlog.put(6, false);
        assert_eq!(backlog.next(), Some((5, 1)));
    }

    #[test]
    fn a_decoder_that_stopped_is_kept_no_more_than_so_many_pictures() {
        let backlog = Backlog::new();
        assert!((0..MOST).all(|frame| !backlog.put(frame, false)));
        assert!(backlog.put(MOST, false));
        assert!(!backlog.put(MOST, false));
        assert_eq!(backlog.next(), Some((0, MOST - 1)));
        // Those after one left out can't be decoded, even with room again.
        backlog.put(MOST, false);
        assert_eq!(backlog.next(), Some((1, MOST - 2)));
        backlog.put(MOST, true);
        backlog.put(MOST + 1, false);
        assert_eq!(backlog.next(), Some((MOST, 1)));
    }

    #[test]
    fn a_key_frame_that_fails_is_asked_for_again_until_the_stream_is_given_up() {
        let mut tries = Tries::default();
        tries.arrived(1);
        assert_eq!(tries.failed(false), Step::Ask);
        assert_eq!(tries.failed(false), Step::Wait);
        assert!(!tries.draws(false) && tries.draws(true));
        for _ in 1..ATTEMPTS {
            assert_eq!(tries.failed(true), Step::Ask);
        }
        assert_eq!(tries.failed(true), Step::GiveUp);
        tries.arrived(2);
        assert_eq!(tries.failed(true), Step::Ask);
        tries.decoded(true);
        assert!(tries.draws(false));
    }
}
