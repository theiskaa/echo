//! How much of another computer's sound waits before it plays. The rules are `SoundJitter` in
//! `Sources/EchoViewer/Sound`, but for packets that never came, and for what the speaker takes at once: it is twice as
//! much here, and is added to the spread, where a Mac keeps the larger of the two.

use super::queue::REORDER;
use std::collections::VecDeque;
use std::time::{Duration, Instant};

const MILLISECOND: usize = 48;
/// The least that waits, in frames, as on a Mac: with packets of 20 ms and a speaker that takes 21 ms at a time, as
/// PipeWire's does by default, it leaves 14 ms for the network.
const LEAST: usize = 60 * MILLISECOND;
/// The most that waits, so sound never falls far behind the picture.
const MOST: usize = 150 * MILLISECOND;
/// What is added for this computer's own unevenness: half of a Mac's, as the speaker's part is added too. Not measured
/// by itself.
const SPARE: usize = 5 * MILLISECOND;
/// How long arrivals count, in spans of a second.
const SPANS: usize = 8;
const SPAN: Duration = Duration::from_secs(1);
/// How much the wait may shrink each second: a millisecond.
const SHRINKS: f64 = MILLISECOND as f64;

/// Measures how unevenly packets arrive: when each came against when its first sample was played there. The spread
/// between the earliest and the latest of the last seconds, a packet's length and what the speaker takes at once is
/// what keeps sound going. It grows at once, as a late packet would cut the sound, and shrinks slowly, as a network
/// that stalled once often does again.
pub struct Jitter {
    packet: usize,
    // The spread waited for now, in frames and parts of one.
    spread: f64,
    // The earliest and the latest arrival of each span, in nanoseconds against the other computer's clock.
    spans: VecDeque<(Instant, i64, i64)>,
    began: Instant,
    measured: Instant,
}

impl Jitter {
    /// A measure for packets of so many frames.
    pub fn new(packet: usize, now: Instant) -> Self {
        Self { packet, spread: 0.0, spans: VecDeque::new(), began: now, measured: now }
    }

    /// The frames to keep waiting now for a speaker that takes so many at once.
    pub fn aim(&self, at_once: usize) -> usize {
        (self.spread as usize + self.packet + at_once + SPARE).clamp(LEAST, MOST)
    }

    /// A packet came, whose first sample was played at so many nanoseconds of the other computer's clock.
    pub fn arrived(&mut self, played: u64, now: Instant) {
        let transit = (now.duration_since(self.began).as_nanos() as i64).wrapping_sub(played as i64);
        self.spans.retain(|(start, ..)| now.duration_since(*start) < SPAN * SPANS as u32);
        match self.spans.back_mut() {
            Some((start, early, late)) if now.duration_since(*start) < SPAN => {
                (*early, *late) = (transit.min(*early), transit.max(*late));
            }
            _ => self.spans.push_back((now, transit, transit)),
        }
        self.measure(now);
    }

    /// So many packets in a row were given up: they are as late as what came after them had to wait.
    pub fn missed(&mut self, packets: usize, now: Instant) {
        let waited = REORDER.as_nanos() as i64 + (packets * self.packet * 1_000_000 / MILLISECOND) as i64;
        if let Some((_, early, late)) = self.spans.back_mut() {
            *late = (*late).max(early.saturating_add(waited));
        }
        self.measure(now);
    }

    fn measure(&mut self, now: Instant) {
        let early = self.spans.iter().map(|(_, early, _)| *early).min().unwrap_or(0);
        let late = self.spans.iter().map(|(_, _, late)| *late).max().unwrap_or(0);
        // Clocks that jumped read as the most there is.
        let spread = usize::try_from(late.wrapping_sub(early)).map_or(MOST, |ns| ns / 1_000 * MILLISECOND / 1_000);
        let shrunk = self.spread - now.duration_since(self.measured).as_secs_f64() * SHRINKS;
        self.spread = shrunk.max(spread.min(MOST) as f64);
        self.measured = now;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const PACKET: usize = 20 * MILLISECOND;

    // Packets of 20 ms from one second to another, each this many milliseconds late.
    fn arrive(jitter: &mut Jitter, start: Instant, seconds: std::ops::Range<u64>, late: impl Fn(u64) -> u64) {
        for at in (seconds.start * 50..seconds.end * 50).map(|packet| packet * 20) {
            jitter.arrived((7_000 + at) * 1_000_000, start + Duration::from_millis(at + late(at)));
        }
    }

    #[test]
    fn on_a_steady_network_the_least_waits_and_more_for_a_speaker_that_takes_much_at_once() {
        let start = Instant::now();
        let mut jitter = Jitter::new(PACKET, start);
        assert_eq!(jitter.aim(1024), LEAST);
        arrive(&mut jitter, start, 0..3, |_| 5);
        assert_eq!(jitter.aim(1024), LEAST);
        assert_eq!(jitter.aim(2048), 2048 + PACKET + SPARE);
        assert_eq!(jitter.aim(48_000), MOST);
    }

    #[test]
    fn a_stall_raises_the_wait_at_once_and_it_shrinks_a_millisecond_a_second_once_forgotten() {
        let start = Instant::now();
        let mut jitter = Jitter::new(PACKET, start);
        arrive(&mut jitter, start, 0..1, |at| if at == 500 { 60 } else { 0 });
        let raised = 60 * MILLISECOND + PACKET + 1024 + SPARE;
        assert_eq!(jitter.aim(1024), raised);
        arrive(&mut jitter, start, 1..8, |_| 0);
        assert_eq!(jitter.aim(1024), raised, "the stall still counts");
        arrive(&mut jitter, start, 8..18, |_| 0);
        let shrunk = raised - jitter.aim(1024);
        assert!((9 * MILLISECOND..=11 * MILLISECOND).contains(&shrunk), "{shrunk} frames");
    }

    #[test]
    fn a_packet_given_up_raises_the_wait_so_that_the_next_one_lost_plays_through() {
        let start = Instant::now();
        let mut jitter = Jitter::new(PACKET, start);
        arrive(&mut jitter, start, 0..1, |_| 0);
        jitter.missed(1, start + SPAN);
        // The one lost, and the wait of the one after it.
        assert_eq!(jitter.aim(1024), 40 * MILLISECOND + PACKET + 1024 + SPARE);
        jitter.missed(2, start + SPAN);
        assert_eq!(jitter.aim(1024), 60 * MILLISECOND + PACKET + 1024 + SPARE);
    }

    #[test]
    fn a_clock_that_jumps_asks_for_the_most_and_no_more() {
        let start = Instant::now();
        let mut jitter = Jitter::new(PACKET, start);
        jitter.arrived(0, start);
        jitter.arrived(u64::MAX / 2, start + SPAN / 2);
        assert_eq!(jitter.aim(480), MOST);
    }
}
