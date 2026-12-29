//! How fast files may leave, so that the picture and input never wait long behind them: `SidePace` and `PaceSchedule`,
//! whose rules, numbers and measurements these are. The rate climbs quickly while the round trip stays at what the
//! path gives, then keeps the queue it adds near a small target.
//!
//! Measured here on links modelled with netem, one fetch each, against the credit window alone. At 12 Mbit/s with 10 ms
//! each way, give or take 4, 8 MB took 6.9 s instead of 5.8, and the round trip's median went from 22 ms to 31 (95th
//! percentile 60) instead of 112 (135). At 40 Mbit/s with 5 ms each way, 25 MB took 7.5 s instead of 5.9, and the
//! median went from 11 ms to 25 (43) instead of 33 (48). Not measured beside a picture, or on a real link.

use super::receive::TOP_UP;
use crate::wire::{FILE_CREDIT_WINDOW, HEADER_SIZE};
use std::ops::RangeInclusive;
use std::time::Duration;

const MILLISECOND: u64 = 1_000_000;
const SECOND: u64 = 1_000 * MILLISECOND;
// Bytes a second: never so slow that a file stops moving, never faster than a fast wired network.
const RATES: RangeInclusive<f64> = 64_000.0..=200_000_000.0;
// What a Wi-Fi with a picture on it carries.
const STARTING: f64 = 250_000.0;
// A piece is this much of the rate, so that one never sits long in front of a frame.
const PIECE: u64 = 5 * MILLISECOND;
// At least a packet.
const LEAST_PIECE: usize = 1_200;
// The largest piece, which with its header is one top-up of credit, and how often it is halved for a slower rate. So
// pieces fill the credit window, and credit comes back as each top-up of them is taken. Of any other size the last one
// waits outside the window, for credit the other device keeps until it came. With netem and nothing else on the link,
// 100 MB at 12 ms there and back took 6.8 s instead of 8.1, and 40 MB at 42 ms 8.0 s instead of 10.2.
const MOST_PIECE: usize = TOP_UP - HEADER_SIZE;
const HALVES: u32 = 5;
// The rate changes at most this often.
const STEP: u64 = 100 * MILLISECOND;
// The queue is read from the least of this many probes: it adds to every one alike, and a Wi-Fi's own swings seldom to
// four in a row.
const RECENT: usize = 4;
// Each second's least round trip is kept for ten seconds. The base sits at most this far over the least of them.
const SPAN: u64 = SECOND;
const LEASTS: usize = 10;
const CEILING: u64 = 40 * MILLISECOND;
// How far apart two readings of a drained path may be.
const FLAT: u64 = 20 * MILLISECOND;
// The base is the median of this many readings, taken while nothing was sent, or in dips.
const IDLE_READINGS: usize = 10;
const DIP_READINGS: usize = 3;
// By then the queue a transfer left has drained.
const IDLE: u64 = 2 * SECOND;
// The queue files may add: half the path's own swing over the last five seconds, within these.
const TARGETS: RangeInclusive<u64> = 10 * MILLISECOND..=30 * MILLISECOND;
const SPREADS: usize = 5;
// How much the rate grows in a step: this until a queue first shows, then up to the next, less as it nears the target.
const QUICK_RISE: f64 = 0.25;
const GAIN: f64 = 0.1;
// Past the target it falls by this for each target's worth over, at most to half.
const CUT: f64 = 0.05;
const DEEPEST: f64 = 0.5;
// What the link carried is read over this long.
const CARRIED: u64 = 500 * MILLISECOND;
// After this long of sending the rate drops to its least until the queue has drained, and for `SETTLED` more, in which
// the base is read.
const DIP_EVERY: u64 = 8 * SECOND;
const DIP: u64 = 300 * MILLISECOND;
const SETTLED: u64 = 150 * MILLISECOND;
const LONGEST_DRAIN: u64 = 2 * SECOND;
// A queue that stays past the target this long dips at once, but not this soon after a dip.
const STUCK: u64 = 500 * MILLISECOND;
const EARLIEST_DIP: u64 = 2 * SECOND;
// What may be on its way, as what the rate sends in this long.
const FLIGHT: u64 = 250 * MILLISECOND;
// The rate rises only while what was sent kept up with this share of it.
const USED: f64 = 0.5;

/// The rate files leave at, set by the round trips of clock probes. Times are in nanoseconds, on one clock.
pub struct Pace {
    rate: f64,
    cuts: u32,
    trips: Vec<u64>,
    leasts: Vec<u64>,
    // How far each second's median sat over its least.
    spreads: Vec<u64>,
    span_start: Option<u64>,
    span_trips: Vec<u64>,
    last_step: Option<u64>,
    sent_since_step: usize,
    sends: Vec<(u64, usize)>,
    is_quick: bool,
    // When files began to go without a break, or the last dip ended.
    sending_since: Option<u64>,
    last_sent: Option<u64>,
    dipping: Option<Dipping>,
    reading: Option<Reading>,
    readings: Vec<u64>,
    dips_read: Vec<u64>,
    // What a dip read once the path's own round trip rose.
    raised: Option<u64>,
    // Since when the queue has stayed past the target, and the rate as it first did.
    past_since: Option<u64>,
    before_queue: Option<f64>,
}

struct Dipping {
    until: u64,
    // The rate to come back to.
    rate: f64,
}

// The span whose probes read the base in a dip.
struct Reading {
    start: u64,
    from: u64,
    until: u64,
    least: Option<u64>,
    // The least of the probes sent just before the span.
    before: Option<u64>,
    // The rate before the queue that led to the dip.
    rate: f64,
}

// What closed with a step.
struct Step {
    sent: usize,
    has_kept_up: bool,
    // Bytes a second, over the last span.
    carried: f64,
}

impl Pace {
    pub fn new() -> Self {
        Self {
            rate: STARTING,
            cuts: 0,
            trips: Vec::new(),
            leasts: Vec::new(),
            spreads: Vec::new(),
            span_start: None,
            span_trips: Vec::new(),
            last_step: None,
            sent_since_step: 0,
            sends: Vec::new(),
            is_quick: true,
            sending_since: None,
            last_sent: None,
            dipping: None,
            reading: None,
            readings: Vec::new(),
            dips_read: Vec::new(),
            raised: None,
            past_since: None,
            before_queue: None,
        }
    }

    /// Bytes a second.
    pub fn rate(&self) -> f64 {
        self.rate
    }

    /// How often a queue past the target cut the rate.
    pub fn cuts(&self) -> u32 {
        self.cuts
    }

    /// The size of the next piece.
    pub fn piece(&self) -> usize {
        let most = self.over(PIECE).clamp(LEAST_PIECE, MOST_PIECE);
        let mut even = (0..=HALVES).map(|halves| (TOP_UP >> halves) - HEADER_SIZE);
        even.find(|piece| *piece <= most).unwrap_or(most)
    }

    /// The most that may be sent and not yet given back as credit: never under a top-up and the largest piece, or the
    /// credit couldn't come back.
    pub fn unread(&self) -> usize {
        self.over(FLIGHT).clamp(TOP_UP + HEADER_SIZE + MOST_PIECE, FILE_CREDIT_WINDOW)
    }

    /// How long after bytes leave the next may follow. A piece sized before a dip and sent in it holds the rest no
    /// longer than the dip.
    pub fn gap(&self, bytes: usize) -> Duration {
        Duration::from_nanos(((bytes as f64 / self.rate * SECOND as f64) as u64).min(DIP))
    }

    fn over(&self, span: u64) -> usize {
        (self.rate * span as f64 / SECOND as f64) as usize
    }

    pub fn sent(&mut self, bytes: usize) {
        self.sent_since_step += bytes;
    }

    /// A probe came back `at` this time after a round trip, without the time the other device held it.
    pub fn heard(&mut self, trip: u64, at: u64) {
        keep(&mut self.trips, trip, RECENT);
        if let (Some(raised), Some(recent)) = (self.raised, self.recent())
            && recent + CEILING < raised
        {
            self.raised = None;
        }
        self.read(trip, at);
        self.remember(trip, at);
        self.adjust(at);
    }

    fn recent(&self) -> Option<u64> {
        if self.trips.len() == RECENT { self.trips.iter().min().copied() } else { None }
    }

    // The least of the last ten seconds, or what a dip read since the path's own round trip rose.
    fn floor(&self) -> Option<u64> {
        let least = self.leasts.iter().chain(&self.span_trips).min()?;
        Some((*least).max(self.raised.unwrap_or(0)))
    }

    // What the recent round trip reads while files add no queue. Before any reading it is the least of the probes,
    // which errs towards cutting.
    fn base(&self) -> Option<u64> {
        let floor = self.floor()?;
        Some(upper_median(&self.readings).map_or(floor, |reading| reading.min(floor + CEILING)))
    }

    fn queue(&self) -> Option<u64> {
        let recent = self.recent()?;
        Some(recent.saturating_sub(self.base()?))
    }

    fn target(&self) -> u64 {
        let (least, most) = TARGETS.into_inner();
        upper_median(&self.spreads).map_or(most, |spread| (spread / 2).clamp(least, most))
    }

    // Reads the base from the probes sent in a dip's last moment, once one sent after it came back.
    fn read(&mut self, trip: u64, at: u64) {
        let Some(reading) = &mut self.reading else { return };
        let sent_at = at.saturating_sub(trip);
        let least = |so_far: Option<u64>| Some(so_far.map_or(trip, |least| least.min(trip)));
        if sent_at >= reading.until {
            let (least, before, rate) = (reading.least, reading.before, reading.rate);
            self.reading = None;
            if let Some(least) = least {
                keep(&mut self.dips_read, least, DIP_READINGS);
                self.readings.clone_from(&self.dips_read);
                self.follow(least, before, rate);
            }
        } else if sent_at >= reading.from {
            reading.least = least(reading.least);
        } else if sent_at >= reading.start {
            reading.before = least(reading.before);
        }
    }

    // A dip whose every probe sat past the ceiling and the target, and whose round trip had stopped falling, says that
    // the path's own rose: it is the base from then, and the rate goes back to where it was before the rise was taken
    // for a queue.
    fn follow(&mut self, least: u64, before: Option<u64>, rate: f64) {
        let whole = before.map_or(least, |before| before.min(least));
        let swing = FLAT.max(self.target());
        if self.raised.is_some_and(|raised| whole + swing < raised) {
            self.raised = None;
        }
        let has_settled = before.is_some_and(|before| before <= least + swing);
        let has_risen = self.floor().is_some_and(|floor| whole > floor + CEILING + self.target());
        if !has_settled || !has_risen {
            return;
        }
        self.raised = Some(whole);
        self.dips_read = vec![whole];
        self.readings = vec![whole];
        let goes_on = self.dipping.as_mut().map_or(&mut self.rate, |dipping| &mut dipping.rate);
        *goes_on = goes_on.max(rate);
    }

    // Closes each second into its least and how far its median sits over that.
    fn remember(&mut self, trip: u64, at: u64) {
        let start = *self.span_start.get_or_insert(at);
        self.span_trips.push(trip);
        if at < start + SPAN {
            return;
        }
        self.span_trips.sort_unstable();
        let least = self.span_trips[0];
        let median = self.span_trips[(self.span_trips.len() - 1) / 2];
        keep(&mut self.leasts, least, LEASTS);
        keep(&mut self.spreads, median - least, SPREADS);
        self.span_trips.clear();
        self.span_start = Some(at);
    }

    fn adjust(&mut self, at: u64) {
        let Some(step) = self.close(at) else { return };
        if let Some(dipping) = &self.dipping {
            if at >= dipping.until {
                self.rate = dipping.rate;
                self.dipping = None;
                self.sending_since = Some(at);
            }
            return;
        }
        // Between transfers the rate stays where the last one left it.
        let Some(queue) = self.queue().filter(|_| step.carried > 0.0) else {
            (self.sending_since, self.past_since, self.before_queue) = (None, None, None);
            return;
        };
        let since = *self.sending_since.get_or_insert(at);
        // It waits for credit, or is past the transfer's end, whose queue is no reason to cut the next one's rate.
        if step.sent == 0 {
            return;
        }
        let target = self.target();
        let is_past = queue > target;
        self.past_since = if is_past { self.past_since.or(Some(at)) } else { None };
        self.before_queue = if is_past { self.before_queue.or(Some(self.rate)) } else { None };
        let is_stuck = self.past_since.is_some_and(|past| at >= past + STUCK) && at >= since + EARLIEST_DIP;
        if is_stuck || (at >= since + DIP_EVERY && !is_past) {
            return self.dip(at, queue, step.carried);
        }
        // Counted only over a whole span of sending: the one before holds the time it sat idle, or at its least.
        let carried = (at >= since + CARRIED).then_some(step.carried);
        self.steer(queue, target, step.has_kept_up, carried);
    }

    // Closes a step once one has passed, with the round trip read as the base when nothing left for a while.
    fn close(&mut self, at: u64) -> Option<Step> {
        let last = self.last_step.unwrap_or(at);
        if self.last_step.is_some() && at < last + STEP {
            return None;
        }
        let elapsed = at.saturating_sub(last) as f64 / SECOND as f64;
        let sent = std::mem::take(&mut self.sent_since_step);
        let has_kept_up = elapsed > 0.0 && sent as f64 >= self.rate * elapsed * USED;
        self.sends.push((at, sent));
        self.sends.retain(|(sent_at, _)| sent_at + CARRIED > at);
        let carried = self.sends.iter().map(|(_, bytes)| *bytes as f64).sum::<f64>() * SECOND as f64 / CARRIED as f64;
        self.last_step = Some(at);
        if sent > 0 {
            self.last_sent = Some(at);
        } else if self.dipping.is_none()
            && self.last_sent.is_none_or(|sent| at >= sent + IDLE)
            && let Some(recent) = self.recent()
        {
            if !self.dips_read.is_empty() {
                self.dips_read.clear();
                self.readings.clear();
            }
            keep(&mut self.readings, recent, IDLE_READINGS);
        }
        Some(Step { sent, has_kept_up, carried })
    }

    // Drops to the least until the queue has drained and the probes after it have come back.
    fn dip(&mut self, at: u64, queue: u64, carried: f64) {
        let draining = (self.unread() as f64 / carried * SECOND as f64) as u64;
        let drained = at + queue.max(draining).max(DIP - SETTLED).min(LONGEST_DRAIN);
        let until = drained + SETTLED;
        self.dipping = Some(Dipping { until, rate: self.rate });
        let rate = self.before_queue.unwrap_or(self.rate);
        self.reading = Some(Reading { start: at, from: drained, until, least: None, before: None, rate });
        self.past_since = None;
        self.rate = *RATES.start();
    }

    // Past the target the rate falls, from what the link carried when it wasn't kept to; under it, it rises while it
    // is kept to.
    fn steer(&mut self, queue: u64, target: u64, has_kept_up: bool, carried: Option<f64>) {
        let off = (target as f64 - queue as f64) / target as f64;
        let rate = if off < 0.0 {
            self.is_quick = false;
            self.cuts += 1;
            let from = carried.filter(|_| !has_kept_up).map_or(self.rate, |carried| carried.min(self.rate));
            from * (1.0 + CUT * off).max(DEEPEST)
        } else if has_kept_up {
            self.is_quick &= queue < target / 2;
            self.rate * (1.0 + if self.is_quick { QUICK_RISE } else { GAIN * off })
        } else {
            return;
        };
        self.rate = rate.clamp(*RATES.start(), *RATES.end());
    }
}

// Keeps the last of these.
fn keep(values: &mut Vec<u64>, value: u64, most: usize) {
    values.push(value);
    if values.len() > most {
        values.remove(0);
    }
}

fn upper_median(values: &[u64]) -> Option<u64> {
    let mut sorted = values.to_vec();
    sorted.sort_unstable();
    sorted.get(sorted.len() / 2).copied()
}

// Shorter waits are added up: a folder of small files would otherwise sleep once for each.
const LEAST_WAIT: Duration = Duration::from_millis(2);
// How far behind the sender may catch up without waiting, so that time lost is made up without a burst.
const CATCH_UP: Duration = Duration::from_millis(10);

/// When each piece is due: a gap after the one before it was due, not after it left, so that the time it takes to send
/// and a sleep's lateness count against the gap.
#[derive(Default)]
pub struct Schedule {
    due: Option<Duration>,
}

impl Schedule {
    /// A piece left `now`, and the next may follow after `gap`: how long to wait for it, if at all.
    pub fn sent(&mut self, now: Duration, gap: Duration) -> Option<Duration> {
        let due = self.due.unwrap_or(now).max(now.saturating_sub(CATCH_UP)).min(now + LEAST_WAIT) + gap;
        self.due = Some(due);
        due.checked_sub(now).filter(|wait| *wait >= LEAST_WAIT)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const EVERY: u64 = 50 * MILLISECOND;

    // Probes for `seconds`, each with the round trip that `trip` gives in milliseconds, while files go at the rate.
    fn drive(pace: &mut Pace, from: u64, seconds: u64, is_sending: bool, trip: impl Fn(u64) -> u64) {
        for at in (from * SECOND..(from + seconds) * SECOND).step_by(EVERY as usize) {
            if is_sending {
                pace.sent((pace.rate() / 20.0) as usize);
            }
            pace.heard(trip(at / MILLISECOND) * MILLISECOND, at);
        }
    }

    // How the first cut changes the rate, on a path that held 20 ms and then gives `trip`.
    fn first_cut(trip: u64) -> f64 {
        let mut pace = Pace::new();
        drive(&mut pace, 0, 3, true, |_| 20);
        for at in (3 * SECOND..4 * SECOND).step_by(EVERY as usize) {
            let before = pace.rate();
            pace.sent((before / 20.0) as usize);
            pace.heard(trip * MILLISECOND, at);
            if pace.cuts() > 0 {
                return pace.rate() / before;
            }
        }
        panic!("nothing was cut");
    }

    #[test]
    fn a_queue_past_the_target_cuts_the_rate_the_more_the_longer_it_is() {
        // On a steady path the target is 10 ms: 40 ms over the path's own is three targets' worth too much.
        assert!((first_cut(60) - 0.85).abs() < 0.01);
        assert!((first_cut(520) - 0.5).abs() < 0.01);
    }

    #[test]
    fn the_rate_rises_only_while_it_is_kept_to() {
        let mut idle = Pace::new();
        drive(&mut idle, 0, 5, false, |_| 20);
        assert_eq!(idle.rate(), STARTING);
        let mut sending = Pace::new();
        drive(&mut sending, 0, 3, true, |_| 2);
        assert!(sending.rate() > 20e6);
        assert_eq!(sending.piece(), MOST_PIECE);
        assert_eq!(4 * (HEADER_SIZE + MOST_PIECE), FILE_CREDIT_WINDOW);
        assert_eq!(sending.unread(), FILE_CREDIT_WINDOW);
    }

    #[test]
    fn pieces_fill_the_credit_window_at_any_rate_but_the_slowest() {
        let mut pace = Pace::new();
        for rate in [500e3, 1e6, 3e6, 11e6, 13e6, 14e6, 200e6] {
            pace.rate = rate;
            let piece = pace.piece();
            assert_eq!(TOP_UP % (piece + HEADER_SIZE), 0, "{piece} at {rate}");
            assert!(piece as f64 <= rate / 200.0 && (piece == MOST_PIECE || piece as f64 > rate / 401.0));
        }
    }

    #[test]
    fn at_its_least_a_piece_is_a_packet_and_credit_can_still_come_back() {
        let mut pace = Pace::new();
        drive(&mut pace, 0, 6, true, |_| 2);
        drive(&mut pace, 6, 30, true, |at| 2 + (at - 6_000) / 10);
        assert_eq!(pace.rate(), *RATES.start());
        assert_eq!(pace.piece(), LEAST_PIECE);
        assert_eq!(pace.unread(), 131_072);
        assert_eq!(pace.gap(64_000), Duration::from_nanos(DIP));
    }

    #[test]
    fn a_long_transfer_dips_for_a_moment_and_comes_back() {
        let mut pace = Pace::new();
        drive(&mut pace, 0, 8, true, |_| 20);
        let before = pace.rate();
        let mut dipped = 0;
        for at in (8 * SECOND..9 * SECOND).step_by(EVERY as usize) {
            pace.sent((pace.rate() / 20.0) as usize);
            pace.heard(20 * MILLISECOND, at);
            dipped += u64::from(pace.rate() == *RATES.start()) * EVERY;
        }
        assert!((DIP..=DIP + STEP).contains(&dipped));
        assert!(pace.rate() >= before);
    }

    #[test]
    fn a_path_whose_own_round_trip_rose_isnt_taken_for_a_queue() {
        let mut pace = Pace::new();
        drive(&mut pace, 0, 6, false, |_| 20);
        drive(&mut pace, 6, 4, true, |_| 20);
        let before = pace.rate();
        drive(&mut pace, 10, 5, true, |_| 120);
        assert!(pace.rate() > before * 0.8, "{} after {before}", pace.rate());
    }

    #[test]
    fn a_late_piece_is_made_up_for_without_a_burst() {
        let ms = Duration::from_millis;
        let mut schedule = Schedule::default();
        assert_eq!(schedule.sent(ms(0), ms(5)), Some(ms(5)));
        // Sent 3 ms late, so the wait is that much shorter.
        assert_eq!(schedule.sent(ms(8), ms(5)), Some(ms(2)));
        // Far too late: no more than 10 ms of it is made up.
        assert_eq!(schedule.sent(ms(100), ms(5)), None);
        assert_eq!(schedule.sent(ms(100), ms(5)), None);
        assert_eq!(schedule.sent(ms(100), ms(5)), Some(ms(5)));
        // Waits too short to sleep for add up.
        let mut small = Schedule::default();
        assert_eq!(small.sent(ms(0), ms(1)), None);
        assert_eq!(small.sent(ms(0), ms(1)), Some(ms(2)));
    }
}
