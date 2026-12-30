//! Another computer's sound put in order as it arrives. The rules are `SoundQueue` in `Sources/EchoViewer/Sound`.

use super::MILLISECOND;
use crate::wire::{SoundPacket, SoundProfile};
use std::collections::BTreeMap;
use std::time::{Duration, Instant};

/// How long a packet waits for an earlier one before that one is given up: two of 10 ms, as on a Mac.
pub const REORDER: Duration = Duration::from_millis(20);

/// One packet's place in what plays, in order.
#[derive(Clone, Debug, PartialEq)]
pub enum Piece {
    Sound(Vec<u8>),
    /// One that never came: its time is filled, never waited for.
    Missing,
    /// The run ended in silence: nothing comes until a new one.
    Quiet,
}

/// Puts one setup's packets in order. One of another setup or of an earlier run, a second copy, and one later than its
/// turn are dropped. One before its turn waits for those before it, until as many wait as may or the first of them has
/// waited its time: then the one missing is given up. Nothing here grows with a gap.
pub struct Queue {
    epoch: u32,
    // How many may wait for an earlier one.
    depth: usize,
    run: u32,
    // Whether a packet of the run came, and whether the run ended.
    heard: bool,
    ended: bool,
    // The sequence whose turn it is.
    next: u32,
    waiting: BTreeMap<u32, (Piece, Instant)>,
    pub dropped: usize,
}

impl Queue {
    pub fn new(epoch: u32, profile: SoundProfile) -> Self {
        // As many as arrive in the time one is waited for, and one more, so that one can come ahead of its turn.
        let depth = REORDER.as_millis() as usize * MILLISECOND / profile.frames() + 1;
        Self { epoch, depth, run: 0, heard: false, ended: false, next: 0, waiting: BTreeMap::new(), dropped: 0 }
    }

    /// When the packet missing now is given up, unless it comes. None while none waits for it.
    pub fn deadline(&self) -> Option<Instant> {
        self.waiting.values().map(|(_, at)| *at + REORDER).min()
    }

    /// Takes a packet in. What is ready to play now, in order: nothing when it waits, or was dropped.
    pub fn put(&mut self, packet: SoundPacket, now: Instant) -> Vec<Piece> {
        let SoundPacket { epoch, run, sequence, opus, .. } = packet;
        if epoch != self.epoch || run < self.run || (run == self.run && self.ended) {
            self.dropped += 1;
            return Vec::new();
        }
        // What waited past its time goes first, so a packet that comes after that is too late.
        let mut ready = self.due(now);
        if run > self.run {
            // The quiet that ended the run before was lost.
            if self.heard && !self.ended {
                ready.push(Piece::Quiet);
            }
            self.dropped += self.waiting.len();
            self.waiting.clear();
            // A run is numbered from 0: an earlier packet of it that is late is still waited for.
            let next = if sequence as usize <= self.depth { 0 } else { sequence };
            (self.run, self.ended, self.next) = (run, false, next);
        }
        self.heard = true;
        // One before its turn, late or a second copy, reads as far ahead, past any sequence of a run's life.
        let ahead = sequence.wrapping_sub(self.next);
        if ahead > i32::MAX as u32 || self.waiting.contains_key(&sequence) {
            self.dropped += 1;
            return ready;
        }
        // So far ahead that all that is missing before it would be given up: the run starts again here.
        if ahead as usize > self.depth {
            self.dropped += self.waiting.len();
            self.waiting.clear();
            ready.push(Piece::Quiet);
            self.next = sequence;
        }
        let quiet = opus.is_empty();
        self.waiting.insert(sequence, (if quiet { Piece::Quiet } else { Piece::Sound(opus) }, now));
        self.flush(quiet, now, &mut ready);
        ready
    }

    /// What is ready once a missing packet has been waited for long enough.
    pub fn due(&mut self, now: Instant) -> Vec<Piece> {
        let mut ready = Vec::new();
        self.flush(false, now, &mut ready);
        ready
    }

    fn flush(&mut self, quiet: bool, now: Instant, ready: &mut Vec<Piece>) {
        while let Some(deadline) = self.deadline() {
            match self.waiting.remove(&self.next) {
                Some((piece, _)) => {
                    if piece == Piece::Quiet {
                        self.ended = true;
                        self.dropped += self.waiting.len();
                        self.waiting.clear();
                    }
                    ready.push(piece);
                }
                None if quiet || self.waiting.len() >= self.depth || now >= deadline => ready.push(Piece::Missing),
                None => return,
            }
            self.next = self.next.wrapping_add(1);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn packet(run: u32, sequence: u32) -> SoundPacket {
        SoundPacket { epoch: 3, run, sequence, first_sample: 0, opus: vec![sequence as u8 | 0x80] }
    }

    fn quiet(run: u32, sequence: u32) -> SoundPacket {
        SoundPacket { opus: Vec::new(), ..packet(run, sequence) }
    }

    fn sound(sequence: u32) -> Piece {
        Piece::Sound(vec![sequence as u8 | 0x80])
    }

    // Three packets of 10 ms may wait.
    fn queue() -> (Queue, Instant) {
        (Queue::new(3, SoundProfile::Local), Instant::now())
    }

    const fn ms(ms: u64) -> Duration {
        Duration::from_millis(ms)
    }

    #[test]
    fn what_is_lost_doubled_or_late_plays_in_order_once_each_with_the_lost_one_missing() {
        let (mut queue, now) = queue();
        let mut played = Vec::new();
        for sequence in [0, 1, 2, 4, 5, 6, 7, 7, 9, 8, 10] {
            played.extend(queue.put(packet(1, sequence), now));
        }
        let wanted: Vec<Piece> = (0..=10).map(|at| if at == 3 { Piece::Missing } else { sound(at) }).collect();
        assert_eq!(played, wanted);
        assert_eq!(queue.dropped, 1);
    }

    #[test]
    fn another_setups_and_an_earlier_runs_packets_are_dropped() {
        let (mut queue, now) = queue();
        assert_eq!(queue.put(SoundPacket { epoch: 2, ..packet(1, 0) }, now), []);
        assert_eq!(queue.put(packet(2, 0), now), [sound(0)]);
        assert_eq!(queue.put(packet(1, 1), now), []);
        assert_eq!(queue.put(packet(2, 0), now), []);
        assert_eq!(queue.dropped, 3);
    }

    #[test]
    fn a_missing_packet_is_given_up_once_the_next_has_waited_twenty_milliseconds_and_then_is_too_late() {
        let (mut queue, now) = queue();
        queue.put(packet(1, 0), now);
        assert_eq!(queue.deadline(), None);
        assert_eq!(queue.put(packet(1, 2), now + ms(10)), []);
        assert_eq!(queue.put(packet(1, 4), now + ms(15)), []);
        assert_eq!(queue.deadline(), Some(now + ms(30)));
        assert_eq!(queue.due(now + ms(29)), []);
        assert_eq!(queue.due(now + ms(30)), [Piece::Missing, sound(2)]);
        assert_eq!(queue.put(packet(1, 1), now + ms(31)), []);
        assert_eq!(queue.put(packet(1, 3), now + ms(36)), [Piece::Missing, sound(4)]);
        assert_eq!(queue.deadline(), None);
    }

    #[test]
    fn a_runs_first_packets_wait_for_the_earlier_ones_of_it() {
        for profile in [SoundProfile::Local, SoundProfile::Tailnet] {
            let (mut queue, now) = (Queue::new(3, profile), Instant::now());
            assert_eq!(queue.put(packet(1, 1), now), []);
            assert_eq!(queue.put(packet(1, 0), now + ms(1)), [sound(0), sound(1)]);
        }
    }

    #[test]
    fn a_quiet_packet_ends_its_run_and_gives_up_what_is_missing_before_it() {
        let (mut queue, now) = queue();
        queue.put(packet(1, 0), now);
        assert_eq!(queue.put(packet(1, 2), now), []);
        assert_eq!(queue.put(quiet(1, 3), now), [Piece::Missing, sound(2), Piece::Quiet]);
        assert_eq!(queue.put(packet(1, 1), now), []);
        assert_eq!(queue.put(packet(2, 0), now), [sound(0)]);
    }

    #[test]
    fn a_newer_run_ends_the_one_before_whose_quiet_was_lost() {
        let (mut queue, now) = queue();
        queue.put(packet(1, 0), now);
        assert_eq!(queue.put(packet(1, 2), now), []);
        assert_eq!(queue.put(packet(2, 0), now), [Piece::Quiet, sound(0)]);
    }

    #[test]
    fn a_jump_far_ahead_drops_what_waited_and_starts_afresh() {
        let (mut queue, now) = queue();
        queue.put(packet(1, 0), now);
        assert_eq!(queue.put(packet(1, 2), now), []);
        assert_eq!(queue.put(packet(1, 1000), now), [Piece::Quiet, sound(1000)]);
    }
}
