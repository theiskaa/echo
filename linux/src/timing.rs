//! How long the pictures take from the other computer's screen to this one, counted as a Mac counts it: rates over
//! the last second, times over the last five. All times are in billionths of a second.

use std::collections::VecDeque;

const SECOND: u64 = 1_000_000_000;
/// Percentiles are over five seconds: over one, the 95th is just the slowest picture.
const WINDOW: u64 = 5 * SECOND;
/// A picture this long from screen to screen is late.
const LATE: u64 = 150_000_000;
/// Three seconds of probes at one every 50 ms: enough to ride out a busy moment, short enough that the round trip
/// shown is the link's now.
const SAMPLES_KEPT: usize = 60;

/// The value a percent of the way up a sorted list.
fn upper_rank(sorted: &[u64], percent: usize) -> Option<u64> {
    let last = sorted.len().checked_sub(1)?;
    Some(sorted[last.min(sorted.len() * percent / 100)])
}

fn median(mut values: Vec<u64>) -> Option<u64> {
    values.sort_unstable();
    upper_rank(&values, 50)
}

/// A stage the clocks' small error makes negative counts as none.
fn span(from: i64, to: i64) -> u64 {
    to.wrapping_sub(from).max(0) as u64
}

/// A clock probe answered: when it left and came back by this computer's clock, and when the other took and answered
/// it by its own.
#[derive(Clone, Copy, Debug)]
pub struct ClockSample {
    pub sent: u64,
    pub received: u64,
    pub replied: u64,
    pub back: u64,
}

impl ClockSample {
    /// The time on the way there and back, less what the other computer held it.
    pub fn round_trip(&self) -> u64 {
        let total = self.back.saturating_sub(self.sent);
        let away = self.replied.saturating_sub(self.received);
        total.saturating_sub(away)
    }

    /// The other computer's clock less this one's, taking the way there to be as long as the way back.
    pub fn offset(&self) -> i64 {
        let out = self.received.wrapping_sub(self.sent) as i64;
        let back = self.replied.wrapping_sub(self.back) as i64;
        (out / 2).wrapping_add(back / 2)
    }
}

/// The two clocks set against each other by the latest probes.
#[derive(Default)]
struct ClockAlignment {
    samples: VecDeque<ClockSample>,
}

impl ClockAlignment {
    fn add(&mut self, sample: ClockSample) {
        self.samples.push_back(sample);
        while self.samples.len() > SAMPLES_KEPT {
            self.samples.pop_front();
        }
    }

    /// The median round trip.
    fn round_trip(&self) -> Option<u64> {
        let mut trips: Vec<u64> = self.samples.iter().map(ClockSample::round_trip).collect();
        trips.sort_unstable();
        trips.get(trips.len() / 2).copied()
    }

    /// The offset by the probe that travelled fastest: the one least held up on its way.
    fn offset(&self) -> Option<i64> {
        self.samples.iter().min_by_key(|sample| sample.round_trip()).map(ClockSample::offset)
    }
}

/// A picture as it arrived: when the other computer took and encoded it by its clock, and when this one received and
/// decoded it by its own.
#[derive(Clone, Copy, Debug)]
pub struct Arrival {
    pub captured_at: u64,
    pub encoded_at: u64,
    pub received: u64,
    pub decoded: u64,
    pub qp: u8,
    /// It shows an old picture finer, and says nothing of how fast a new one arrives.
    pub sharpening: bool,
}

/// Where the time of a picture that reached the screen went.
struct FrameTiming {
    presented_at: u64,
    qp: u8,
    sharpening: bool,
    encode: u64,
    network: u64,
    decode: u64,
    present: u64,
    glass: u64,
}

impl FrameTiming {
    fn new(arrival: &Arrival, presented: u64, offset: i64) -> Self {
        let captured = (arrival.captured_at as i64).wrapping_sub(offset);
        let encoded = (arrival.encoded_at as i64).wrapping_sub(offset);
        Self {
            presented_at: presented,
            qp: arrival.qp,
            sharpening: arrival.sharpening,
            encode: span(arrival.captured_at as i64, arrival.encoded_at as i64),
            network: span(encoded, arrival.received as i64),
            decode: span(arrival.received as i64, arrival.decoded as i64),
            present: span(arrival.decoded as i64, presented as i64),
            glass: span(captured, presented as i64),
        }
    }
}

/// The picture lately, as the stats card shows it. A time is none when no new picture was shown.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Summary {
    /// Pictures shown in the last second.
    pub frames_per_second: usize,
    /// The median time from the other computer's screen to this one, and the slowest twentieth's.
    pub glass: Option<u64>,
    pub glass_slowest: Option<u64>,
    /// New pictures that took longer than 150 ms from screen to screen.
    pub late: usize,
    /// The median times of capture to encoded there, encoded there to received here, received to decoded, and
    /// decoded to on screen.
    pub encode: Option<u64>,
    pub network: Option<u64>,
    pub decode: Option<u64>,
    pub present: Option<u64>,
    /// Picture data a second.
    pub bytes_per_second: u64,
    /// The newest picture's quantizer.
    pub qp: u8,
}

/// The clocks' alignment and the pictures shown lately, and what they add up to.
#[derive(Default)]
pub struct Timing {
    clocks: ClockAlignment,
    frames: VecDeque<FrameTiming>,
    /// What had arrived when the data was last worked out, and when that was, so each picture counts in one summary
    /// alone.
    counted: (u64, u64),
}

impl Timing {
    /// Counts data from here, as a visit starts, so the time before it isn't counted in.
    pub fn begin(&mut self, now: u64, arrived: u64) {
        self.counted = (arrived, now);
    }

    /// A clock probe came back.
    pub fn replied(&mut self, sample: ClockSample) {
        self.clocks.add(sample);
    }

    /// The link's round trip now.
    pub fn round_trip(&self) -> Option<u64> {
        self.clocks.round_trip()
    }

    /// A picture reached the screen. Until the clocks are aligned its times can't be told, and it isn't counted.
    pub fn shown(&mut self, arrival: &Arrival, presented: u64) {
        let Some(offset) = self.clocks.offset() else {
            return;
        };
        while self.frames.front().is_some_and(|frame| frame.presented_at + WINDOW < presented) {
            self.frames.pop_front();
        }
        self.frames.push_back(FrameTiming::new(arrival, presented, offset));
    }

    /// The summary at `now`, or none when no picture was shown in the last five seconds. Its data is what arrived
    /// since the last summary, shown or not.
    pub fn summary(&mut self, now: u64, arrived: u64) -> Option<Summary> {
        let bytes_per_second = self.data(now, arrived);
        self.frames.retain(|frame| frame.presented_at + WINDOW >= now);
        let newest = self.frames.back()?;
        let frames_per_second = self.frames.iter().filter(|frame| frame.presented_at + SECOND >= now).count();
        let pictures = || self.frames.iter().filter(|frame| !frame.sharpening);
        let mut glass: Vec<u64> = pictures().map(|frame| frame.glass).collect();
        glass.sort_unstable();
        Some(Summary {
            frames_per_second,
            glass: upper_rank(&glass, 50),
            glass_slowest: upper_rank(&glass, 95),
            late: glass.iter().filter(|time| **time > LATE).count(),
            encode: median(pictures().map(|frame| frame.encode).collect()),
            network: median(self.frames.iter().map(|frame| frame.network).collect()),
            decode: median(self.frames.iter().map(|frame| frame.decode).collect()),
            present: median(self.frames.iter().map(|frame| frame.present).collect()),
            bytes_per_second,
            qp: newest.qp,
        })
    }

    /// The bytes that arrived since they were last counted, over the time since, as the tick can come late.
    fn data(&mut self, now: u64, arrived: u64) -> u64 {
        let (bytes, at) = std::mem::replace(&mut self.counted, (arrived, now));
        if now <= at {
            return 0;
        }
        let seconds = (now - at) as f64 / SECOND as f64;
        (arrived.saturating_sub(bytes) as f64 / seconds).round() as u64
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const MS: u64 = 1_000_000;

    /// A probe answered by a clock `ahead` of this one, each way taking `way`, held `held` there.
    fn sample(sent: u64, way: u64, held: u64, ahead: i64) -> ClockSample {
        let received = (sent + way) as i64 + ahead;
        ClockSample {
            sent,
            received: received as u64,
            replied: received as u64 + held,
            back: sent + way + held + way,
        }
    }

    fn arrival(captured: u64, ahead: i64) -> Arrival {
        Arrival {
            captured_at: (captured as i64 + ahead) as u64,
            encoded_at: (captured as i64 + ahead) as u64 + 4 * MS,
            received: captured + 10 * MS,
            decoded: captured + 13 * MS,
            qp: 22,
            sharpening: false,
        }
    }

    #[test]
    fn upper_rank_takes_the_upper_of_two() {
        assert_eq!(upper_rank(&[], 50), None);
        assert_eq!(upper_rank(&[7], 95), Some(7));
        assert_eq!(upper_rank(&[1, 2], 50), Some(2));
        assert_eq!(upper_rank(&[1, 2, 3], 50), Some(2));
        let hundred: Vec<u64> = (0..100).collect();
        assert_eq!(upper_rank(&hundred, 95), Some(95));
        assert_eq!(upper_rank(&hundred, 100), Some(99));
    }

    #[test]
    fn a_probe_tells_the_round_trip_and_the_offset() {
        let ahead = 5_000 * MS as i64;
        let probe = sample(100 * MS, 3 * MS, 2 * MS, ahead);
        assert_eq!(probe.round_trip(), 6 * MS);
        assert_eq!(probe.offset(), ahead);
        let behind = sample(9_000 * MS, 3 * MS, 0, -ahead);
        assert_eq!(behind.offset(), -ahead);
    }

    #[test]
    fn the_fastest_probe_sets_the_offset() {
        let mut clocks = ClockAlignment::default();
        assert_eq!(clocks.offset(), None);
        assert_eq!(clocks.round_trip(), None);
        // One held up on its way back reads the other clock as behind where it is.
        let mut held_up = sample(0, 2 * MS, 0, 0);
        held_up.back += 40 * MS;
        clocks.add(held_up);
        assert_eq!(clocks.offset(), Some(-20 * MS as i64));
        clocks.add(sample(50 * MS, 2 * MS, 0, 0));
        clocks.add(sample(100 * MS, 3 * MS, 0, 0));
        assert_eq!(clocks.offset(), Some(0));
        assert_eq!(clocks.round_trip(), Some(6 * MS));
    }

    #[test]
    fn only_the_latest_probes_are_kept() {
        let mut clocks = ClockAlignment::default();
        clocks.add(sample(0, MS, 0, 0));
        for index in 1..=SAMPLES_KEPT as u64 {
            clocks.add(sample(index * 50 * MS, 4 * MS, 0, 7));
        }
        assert_eq!(clocks.samples.len(), SAMPLES_KEPT);
        assert_eq!(clocks.offset(), Some(7));
        assert_eq!(clocks.round_trip(), Some(8 * MS));
    }

    #[test]
    fn a_picture_is_not_counted_before_the_clocks_are_aligned() {
        let mut timing = Timing::default();
        timing.shown(&arrival(0, 0), 15 * MS);
        assert_eq!(timing.summary(20 * MS, 0), None);
    }

    #[test]
    fn the_summary_says_where_the_time_went() {
        let ahead = -3_000 * MS as i64;
        let mut timing = Timing::default();
        timing.begin(6_000 * MS, 1_000);
        timing.replied(sample(5_990 * MS, 2 * MS, 0, ahead));
        for index in 0..10u64 {
            let captured = 6_000 * MS + index * 100 * MS;
            // The last of them took 200 ms to reach the screen.
            let presented = captured + if index == 9 { 200 * MS } else { 15 * MS };
            timing.shown(&arrival(captured, ahead), presented);
        }
        let summary = timing.summary(7_100 * MS, 551_000).expect("pictures were shown");
        assert_eq!(summary.frames_per_second, 9);
        assert_eq!(summary.glass, Some(15 * MS));
        assert_eq!(summary.glass_slowest, Some(200 * MS));
        assert_eq!(summary.late, 1);
        assert_eq!(summary.encode, Some(4 * MS));
        assert_eq!(summary.network, Some(6 * MS));
        assert_eq!(summary.decode, Some(3 * MS));
        assert_eq!(summary.present, Some(2 * MS));
        assert_eq!(summary.bytes_per_second, 500_000);
        assert_eq!(summary.qp, 22);
        // Nothing more arrives: the rate falls at once, the pictures stay five seconds.
        let later = timing.summary(8_100 * MS, 551_000).expect("still within five seconds");
        assert_eq!(later.frames_per_second, 1);
        assert_eq!(later.bytes_per_second, 0);
        assert_eq!(timing.summary(12_200 * MS, 551_000), None);
    }

    #[test]
    fn sharpening_steps_are_left_out_of_the_delay() {
        let mut timing = Timing::default();
        timing.replied(sample(0, MS, 0, 0));
        let mut step = arrival(100 * MS, 0);
        step.sharpening = true;
        step.qp = 12;
        timing.shown(&step, 400 * MS);
        let summary = timing.summary(500 * MS, 0).expect("a picture was shown");
        assert_eq!((summary.glass, summary.glass_slowest, summary.late, summary.encode), (None, None, 0, None));
        assert_eq!(summary.frames_per_second, 1);
        assert_eq!(summary.decode, Some(3 * MS));
        assert_eq!(summary.qp, 12);
    }

    #[test]
    fn a_stage_the_clocks_make_negative_counts_as_none() {
        let mut timing = Timing::default();
        // A probe held up on its way back reads the other clock 20 ms behind where it is: the picture then seems
        // encoded after it was received, and taken after it was shown.
        let mut held_up = sample(0, 2 * MS, 0, 0);
        held_up.back += 40 * MS;
        timing.replied(held_up);
        timing.shown(&arrival(100 * MS, 0), 115 * MS);
        let summary = timing.summary(200 * MS, 0).expect("a picture was shown");
        assert_eq!((summary.network, summary.glass), (Some(0), Some(0)));
        assert_eq!(summary.decode, Some(3 * MS));
    }
}
