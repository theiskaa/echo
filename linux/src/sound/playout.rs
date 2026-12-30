//! Another computer's sound waiting to play here. The rules are `Playout` in `Sources/EchoViewer/Sound`.

use crate::wire::SOUND_RATE;
use std::collections::VecDeque;

/// How many frames a fade lasts: 2.5 ms, short enough to keep a word whole, long enough not to click.
const FADE: usize = 120;
/// How much faster or slower it plays, at the most, to follow the other computer's clock: a thousandth, under any
/// change of pitch that is heard. It is reached where a quarter of what is to wait is missing or too much.
const DRIFT: f64 = 0.001;
/// How quickly the level it steers by follows the level now, for each 10 ms played: over about half a second.
const FOLLOWS: f64 = 0.02;

/// Sound kept a little ahead of the speaker, which takes it on its own clock. It starts once enough waits, so a late
/// packet doesn't starve it at once, and never falls behind by more than twice that: past it the oldest goes, as the
/// freshest is what the picture shows. What plays never jumps: it fades in where sound starts, out where it ends or
/// runs dry, and across a cut. A run that ended plays out whole, however little of it waits.
pub struct Playout {
    channels: usize,
    // The frames that wait before it starts and that it steers back to, and the most that wait.
    target: usize,
    most: usize,
    samples: VecDeque<f32>,
    plays: bool,
    fading_in: usize,
    // Whether what comes next follows an end, and so fades in.
    cut: bool,
    ending: bool,
    hushed: bool,
    level: f64,
    /// The most frames the speaker took at once, the times it ran dry, and the frames dropped as too much waited.
    pub at_once: usize,
    pub dry: usize,
    pub trimmed: usize,
}

impl Playout {
    pub fn new(channels: usize, target: usize) -> Self {
        Self {
            channels,
            target,
            most: target * 2,
            // Room for all that ever waits, so none is made while the speaker waits for it: a second.
            samples: VecDeque::with_capacity(SOUND_RATE as usize * channels),
            plays: false,
            fading_in: 0,
            cut: false,
            ending: false,
            hushed: false,
            level: 0.0,
            at_once: 0,
            dry: 0,
            trimmed: 0,
        }
    }

    fn waits(&self) -> usize {
        self.samples.len() / self.channels
    }

    /// Keeps so many frames waiting from now. What waits already is never cut for less: it drains as it steers.
    pub fn aim(&mut self, frames: usize) {
        self.target = frames.max(1);
        self.most = (self.target * 2).max(self.most.min(self.waits() + self.target));
    }

    /// Takes sound in, interleaved.
    pub fn push(&mut self, sound: &[f32]) {
        if self.hushed {
            return;
        }
        let from = self.samples.len();
        self.samples.extend(sound);
        self.ending = false;
        if std::mem::take(&mut self.cut) {
            let frames = FADE.min(sound.len() / self.channels);
            for (index, sample) in self.samples.range_mut(from..from + frames * self.channels).enumerate() {
                *sample *= rises(index / self.channels, frames);
            }
        }
        if self.waits() > self.most {
            self.trim();
        }
    }

    /// The sound fell silent there: what waits plays out, and the next starts afresh.
    pub fn end(&mut self) {
        let (frames, from) = (FADE.min(self.waits()), self.samples.len());
        for (index, sample) in self.samples.range_mut(from - frames * self.channels..).enumerate() {
            *sample *= 1.0 - rises(index / self.channels, frames);
        }
        self.cut = true;
        self.ending = from > 0;
    }

    /// Fades out what plays, and plays nothing more.
    pub fn hush(&mut self) {
        self.samples.truncate(if self.plays { FADE * self.channels } else { 0 });
        (self.ending, self.hushed) = (true, true);
    }

    /// Fills what the speaker plays next. How fast it is to play it, 1 being as it came.
    pub fn pull(&mut self, chunk: &mut [f32]) -> f64 {
        chunk.fill(0.0);
        let (frames, waits) = (chunk.len() / self.channels, self.waits());
        self.at_once = self.at_once.max(frames);
        if !self.plays {
            if waits < self.target && !(self.ending && waits > 0) {
                return 1.0;
            }
            (self.plays, self.fading_in, self.level) = (true, FADE, waits as f64);
        }
        let taken = waits.min(frames);
        for (into, sample) in chunk.iter_mut().zip(self.samples.drain(..taken * self.channels)) {
            *into = sample;
        }
        for (index, sample) in chunk.iter_mut().enumerate().take(self.fading_in * self.channels) {
            *sample *= rises(FADE - self.fading_in + index / self.channels, FADE);
        }
        self.fading_in = self.fading_in.saturating_sub(frames);
        if taken < frames {
            self.run_dry(&mut chunk[..taken * self.channels]);
            return 1.0;
        }
        self.level += (FOLLOWS * frames as f64 / 480.0).min(1.0) * (waits as f64 - self.level);
        let off = (self.level - self.target as f64) / self.target as f64;
        1.0 + (off * 4.0).clamp(-1.0, 1.0) * DRIFT
    }

    // What was left fades out, and enough has to wait again.
    fn run_dry(&mut self, left: &mut [f32]) {
        let frames = left.len() / self.channels;
        let fading = FADE.min(frames);
        for (index, sample) in left[(frames - fading) * self.channels..].iter_mut().enumerate() {
            *sample *= 1.0 - rises(index / self.channels, fading);
        }
        self.plays = false;
        // A run that ended played out as it should: only sound that stopped coming ran dry.
        self.dry += usize::from(!std::mem::take(&mut self.ending));
    }

    // The oldest goes, what was to play next fading into what plays now.
    fn trim(&mut self) {
        let dropped = self.waits() - self.target;
        let fading = FADE.min(self.target);
        for index in 0..fading * self.channels {
            let gain = rises(index / self.channels, fading);
            let to = dropped * self.channels + index;
            self.samples[to] = self.samples[index] * (1.0 - gain) + self.samples[to] * gain;
        }
        self.samples.drain(..dropped * self.channels);
        self.trimmed += dropped;
    }
}

// How loud a frame of a fade in is.
fn rises(frame: usize, frames: usize) -> f32 {
    (frame + 1) as f32 / (frames + 1) as f32
}

#[cfg(test)]
mod tests {
    use super::*;

    // The largest step a tone of 440 Hz takes by itself, at a half: a click is a step far larger.
    const STEP: f32 = std::f32::consts::TAU * 440.0 / 48_000.0 * 0.5;

    fn tone(frames: std::ops::Range<usize>) -> Vec<f32> {
        frames.map(|at| ((at as f64 * std::f64::consts::TAU * 440.0 / 48_000.0).sin() * 0.5) as f32).collect()
    }

    fn pull(playout: &mut Playout, chunks: usize) -> Vec<f32> {
        let mut heard = vec![0.0; chunks * 480];
        for chunk in heard.chunks_mut(480) {
            playout.pull(chunk);
        }
        heard
    }

    fn largest_step(samples: &[f32]) -> f32 {
        samples.windows(2).map(|pair| (pair[1] - pair[0]).abs()).fold(0.0, f32::max)
    }

    fn silent(samples: &[f32]) -> bool {
        samples.iter().all(|sample| *sample == 0.0)
    }

    #[test]
    fn nothing_plays_until_enough_waits_then_sound_fades_in() {
        let mut playout = Playout::new(1, 1920);
        playout.push(&tone(0..1440));
        assert!(silent(&pull(&mut playout, 1)));
        playout.push(&tone(1440..2880));
        let heard = pull(&mut playout, 4);
        assert!(!silent(&heard) && largest_step(&heard) <= STEP * 1.05);
        assert_eq!(heard[FADE..], tone(FADE..1920));
    }

    #[test]
    fn running_dry_fades_out_what_is_left_and_waits_for_enough_again() {
        let mut playout = Playout::new(1, 960);
        playout.push(&tone(0..1200));
        let heard = pull(&mut playout, 4);
        assert_eq!(playout.dry, 1);
        assert!(largest_step(&heard) <= STEP * 1.05);
        playout.push(&tone(1200..1680));
        assert!(silent(&pull(&mut playout, 1)));
        playout.push(&tone(1680..2160));
        assert!(largest_step(&pull(&mut playout, 1)) <= STEP * 1.05);
    }

    #[test]
    fn past_the_most_the_oldest_goes_and_what_plays_is_the_freshest() {
        let mut playout = Playout::new(1, 960);
        playout.push(&tone(0..1920));
        pull(&mut playout, 1);
        // The next 40 ms at once, twice as loud.
        let burst: Vec<f32> = tone(1920..3840).into_iter().map(|sample| sample * 2.0).collect();
        playout.push(&burst);
        assert_eq!((playout.waits(), playout.trimmed), (960, 2400));
        let heard = pull(&mut playout, 1);
        assert!(largest_step(&heard) <= STEP * 2.0 * 1.1);
        assert_eq!(heard[FADE..], burst[960 + FADE..1440]);
    }

    #[test]
    fn a_sound_that_ended_plays_out_whole_though_less_than_enough_waits() {
        let mut playout = Playout::new(1, 1920);
        playout.push(&tone(0..840));
        playout.end();
        let heard = pull(&mut playout, 3);
        assert!(!silent(&heard[..840]) && silent(&heard[840..]));
        assert!(largest_step(&heard) <= STEP * 1.05);
        assert_eq!(playout.dry, 0);
        // One that follows an end fades in, though the end still plays.
        playout.push(&tone(0..960));
        playout.end();
        playout.push(&tone(4000..4960));
        assert!(largest_step(&pull(&mut playout, 4)) <= STEP * 1.05);
    }

    #[test]
    fn hushed_it_fades_out_and_takes_nothing_more() {
        let mut playout = Playout::new(1, 960);
        playout.push(&tone(0..1920));
        let before = pull(&mut playout, 1);
        playout.hush();
        playout.push(&tone(1920..3840));
        let after = pull(&mut playout, 4);
        assert!(largest_step(&[before, after.clone()].concat()) <= STEP * 1.05);
        assert!(silent(&after[FADE..]));
    }

    #[test]
    fn a_clock_five_hundred_millionths_fast_or_slow_is_followed_for_ten_minutes() {
        for drift in [0.000_5, -0.000_5] {
            let mut playout = Playout::new(1, 1920);
            let (mut sent, mut speed, mut asked) = (0.0_f64, 1.0, 0.0_f64);
            let (mut least, mut most) = (usize::MAX, 0);
            for tick in 0..60_000 {
                // What the other computer made in 10 ms of this one's clock.
                sent += 480.0 * (1.0 + drift);
                playout.push(&vec![0.1; sent as usize]);
                sent = sent.fract();
                // What the speaker takes for 10 ms, played that much faster.
                asked += 480.0 * speed;
                speed = playout.pull(&mut vec![0.0; asked as usize]);
                asked = asked.fract();
                if tick > 6_000 {
                    (least, most) = (least.min(playout.waits()), most.max(playout.waits()));
                }
            }
            assert_eq!((playout.dry, playout.trimmed), (0, 0));
            // Within an eighth of what is to wait, less the 10 ms just taken: half the most it steers.
            assert!(least >= 1920 - 480 - 250 && most <= 1920 + 250, "{least} to {most} frames waited");
        }
    }

    #[test]
    fn a_lower_aim_never_cuts_what_already_waits_and_a_higher_one_is_waited_for() {
        let mut playout = Playout::new(1, 7200);
        playout.push(&tone(0..12_000));
        playout.aim(2880);
        playout.push(&tone(12_000..12_480));
        assert_eq!((playout.trimmed, playout.waits()), (0, 12_480));

        let mut playout = Playout::new(1, 2880);
        playout.aim(4800);
        playout.push(&tone(0..3000));
        assert!(silent(&pull(&mut playout, 1)));
    }
}
