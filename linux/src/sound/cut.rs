//! What this computer plays, cut into the packets a viewer is sent. The rules are `SoundCutter` and `SoundNumbering` in
//! `Sources/EchoHost/Sound`.

use super::opus::Encoder;
use crate::wire::{SOUND_RATE, SoundPacket, SoundProfile};

/// Cuts sound into Opus packets as it comes. A packet of nothing but silence ends a run of sound: it still goes, as it
/// carries out the last moments the encoder held, and the quiet mark after it. Then nothing goes until sound comes
/// again, as a new run. A jump in the times it was played ends a run the same way.
pub struct Cutter {
    encoder: Encoder,
    epoch: u32,
    run: u32,
    sequence: u32,
    channels: usize,
    // How many samples a packet holds, and how long it lasts, in nanoseconds.
    samples: usize,
    lasts: u64,
    packet: Vec<f32>,
    // When the first sample of the packet was played, and when the next to come is due.
    at: u64,
    due: Option<u64>,
    playing: bool,
}

impl Cutter {
    pub fn new(epoch: u32, profile: SoundProfile) -> Option<Self> {
        let samples = profile.frames() * profile.channels();
        Some(Self {
            encoder: Encoder::new(profile)?,
            epoch,
            run: 1,
            sequence: 0,
            channels: profile.channels(),
            samples,
            lasts: nanoseconds(profile.frames()),
            packet: Vec::with_capacity(samples),
            at: 0,
            due: None,
            playing: false,
        })
    }

    /// Takes what was played, interleaved, from when its first sample was, and hands on the packets that are whole.
    pub fn take(&mut self, played: &[f32], at: u64, send: &mut impl FnMut(SoundPacket)) {
        if self.due.is_some_and(|due| due.abs_diff(at) > self.lasts) {
            if !self.packet.is_empty() {
                self.cut_padded(send);
            }
            if self.playing {
                self.at += self.lasts;
                self.cut_padded(send);
            }
        }
        for (index, sample) in played.iter().enumerate() {
            if self.packet.is_empty() {
                self.at = at + nanoseconds(index / self.channels);
            }
            // What isn't a number is silence: one program's would make all that plays with it unheard.
            self.packet.push(if sample.is_finite() { *sample } else { 0.0 });
            if self.packet.len() == self.samples {
                self.cut(send);
            }
        }
        self.due = Some(at + nanoseconds(played.len() / self.channels));
    }

    fn cut_padded(&mut self, send: &mut impl FnMut(SoundPacket)) {
        self.packet.resize(self.samples, 0.0);
        self.cut(send);
    }

    fn cut(&mut self, send: &mut impl FnMut(SoundPacket)) {
        let sounds = self.packet.iter().any(|sample| *sample != 0.0);
        if sounds || self.playing {
            // One that couldn't be made still takes its number, so the viewer fills its time.
            if let Some(opus) = self.encoder.encode(&self.packet) {
                send(self.numbered(self.at, opus));
            }
            self.sequence = self.sequence.wrapping_add(1);
            if !sounds {
                send(self.numbered(self.at + self.lasts, Vec::new()));
                (self.run, self.sequence) = (self.run.wrapping_add(1).max(1), 0);
                self.encoder.reset();
            }
        }
        self.playing = sounds;
        self.packet.clear();
    }

    fn numbered(&self, first_sample: u64, opus: Vec<u8>) -> SoundPacket {
        SoundPacket { epoch: self.epoch, run: self.run, sequence: self.sequence, first_sample, opus }
    }
}

fn nanoseconds(frames: usize) -> u64 {
    frames as u64 * 1_000_000_000 / u64::from(SOUND_RATE)
}

#[cfg(test)]
mod tests {
    use super::*;

    const LASTS: u64 = 10_000_000;

    fn cutter() -> Cutter {
        Cutter::new(3, SoundProfile::Local).unwrap()
    }

    // So many frames of stereo, all of one loudness.
    fn frames(count: usize, loud: f32) -> Vec<f32> {
        vec![loud; count * 2]
    }

    fn cut(cutter: &mut Cutter, played: &[f32], at: u64) -> Vec<(u32, u32, u64, bool)> {
        let mut sent = Vec::new();
        cutter.take(played, at, &mut |packet| {
            assert_eq!(packet.epoch, 3);
            sent.push((packet.run, packet.sequence, packet.first_sample, packet.is_quiet()));
        });
        sent
    }

    #[test]
    fn sound_is_cut_into_packets_timed_by_their_first_sample_across_buffers() {
        let mut cutter = cutter();
        assert_eq!(cut(&mut cutter, &frames(600, 0.1), 0), [(1, 0, 0, false)]);
        assert_eq!(
            cut(&mut cutter, &frames(840, 0.1), nanoseconds(600)),
            [(1, 1, LASTS, false), (1, 2, 2 * LASTS, false)]
        );
    }

    #[test]
    fn silence_sends_one_packet_more_and_the_quiet_mark_then_nothing_until_a_new_run() {
        let mut cutter = cutter();
        assert_eq!(cut(&mut cutter, &frames(4800, 0.0), 0), []);
        assert_eq!(cut(&mut cutter, &frames(480, 0.1), 10 * LASTS), [(1, 0, 10 * LASTS, false)]);
        assert_eq!(
            cut(&mut cutter, &frames(4800, 0.0), 11 * LASTS),
            [(1, 1, 11 * LASTS, false), (1, 2, 12 * LASTS, true)]
        );
        assert_eq!(cut(&mut cutter, &frames(480, 0.1), 21 * LASTS), [(2, 0, 21 * LASTS, false)]);
    }

    #[test]
    fn a_jump_in_time_ends_the_run_as_silence_would() {
        let mut cutter = cutter();
        // One packet and half of the next, then nothing for a second.
        assert_eq!(cut(&mut cutter, &frames(720, 0.1), 0), [(1, 0, 0, false)]);
        let later = 1_000_000_000;
        assert_eq!(
            cut(&mut cutter, &frames(480, 0.1), later),
            [(1, 1, LASTS, false), (1, 2, 2 * LASTS, false), (1, 3, 3 * LASTS, true), (2, 0, later, false)]
        );
        // After a whole packet as well, and within a packet's time it is no jump.
        assert_eq!(
            cut(&mut cutter, &frames(480, 0.1), 3 * later)[..2],
            [(2, 1, later + LASTS, false), (2, 2, later + 2 * LASTS, true)]
        );
        assert_eq!(cut(&mut cutter, &frames(480, 0.1), 3 * later + 2 * LASTS).len(), 1);
    }

    #[test]
    fn what_isnt_a_number_is_silence() {
        assert_eq!(cut(&mut cutter(), &frames(960, f32::NAN), 0), []);
    }
}
