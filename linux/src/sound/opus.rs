//! Opus through libopus: what every Echo's sound goes in.

use crate::wire::{SOUND_OPUS_MAX, SOUND_RATE, SoundProfile};
use std::ffi::c_int;
use std::ptr::{NonNull, null};

#[repr(C)]
struct RawEncoder([u8; 0]);
#[repr(C)]
struct RawDecoder([u8; 0]);

unsafe extern "C" {
    fn opus_encoder_create(rate: i32, channels: c_int, application: c_int, error: *mut c_int) -> *mut RawEncoder;
    fn opus_encoder_ctl(encoder: *mut RawEncoder, request: c_int, ...) -> c_int;
    fn opus_encode_float(encoder: *mut RawEncoder, pcm: *const f32, frames: c_int, data: *mut u8, most: i32) -> i32;
    fn opus_encoder_destroy(encoder: *mut RawEncoder);
    fn opus_decoder_create(rate: i32, channels: c_int, error: *mut c_int) -> *mut RawDecoder;
    fn opus_decoder_ctl(decoder: *mut RawDecoder, request: c_int, ...) -> c_int;
    fn opus_decode_float(
        decoder: *mut RawDecoder,
        data: *const u8,
        length: i32,
        pcm: *mut f32,
        frames: c_int,
        fec: c_int,
    ) -> c_int;
    fn opus_decoder_destroy(decoder: *mut RawDecoder);
}

const APPLICATION_AUDIO: c_int = 2049;
const SET_BITRATE: c_int = 4002;
const RESET_STATE: c_int = 4028;

/// What Apple's decoder is told before the first packet: seven numbers, big end first, as its own encoder gives them
/// for a profile. Its bit rate stays at "auto" whatever the encoder was set to.
pub fn cookie(profile: SoundProfile) -> Vec<u8> {
    const VOICE: i32 = 2048;
    const AUTO: i32 = -1000;
    [VOICE, SOUND_RATE as i32, profile.frames() as i32, AUTO, profile.channels() as i32, 0, 0]
        .into_iter()
        .flat_map(i32::to_be_bytes)
        .collect()
}

pub struct Encoder {
    raw: NonNull<RawEncoder>,
    samples: usize,
    frames: c_int,
}

// Safe: libopus keeps nothing outside what is handed to it, and only its owner calls it.
unsafe impl Send for Encoder {}

impl Encoder {
    pub fn new(profile: SoundProfile) -> Option<Self> {
        let channels = profile.channels();
        let mut error = 0;
        // Safe: it is made for one or two channels at 48 kHz, which libopus has.
        let raw = unsafe { opus_encoder_create(SOUND_RATE as i32, channels as c_int, APPLICATION_AUDIO, &mut error) };
        let encoder =
            Self { raw: NonNull::new(raw)?, samples: profile.frames() * channels, frames: profile.frames() as c_int };
        // Safe: the request takes one 32-bit number.
        let set = unsafe { opus_encoder_ctl(encoder.raw.as_ptr(), SET_BITRATE, profile.bit_rate() as i32) };
        (set == 0).then_some(encoder)
    }

    /// One packet of its profile's samples, interleaved. None when it couldn't be made.
    pub fn encode(&mut self, samples: &[f32]) -> Option<Vec<u8>> {
        if samples.len() != self.samples {
            return None;
        }
        let mut packet = vec![0; SOUND_OPUS_MAX];
        // Safe: the samples are a packet's, and it writes no more than it is told there is room for.
        let made = unsafe {
            let raw = self.raw.as_ptr();
            opus_encode_float(raw, samples.as_ptr(), self.frames, packet.as_mut_ptr(), packet.len() as i32)
        };
        packet.truncate(usize::try_from(made).ok().filter(|made| *made > 0)?);
        Some(packet)
    }

    /// Starts afresh, so nothing of the sound before carries into what comes next.
    pub fn reset(&mut self) {
        // Safe: the request takes nothing.
        unsafe { opus_encoder_ctl(self.raw.as_ptr(), RESET_STATE) };
    }
}

impl Drop for Encoder {
    fn drop(&mut self) {
        // Safe: it is this one's alone.
        unsafe { opus_encoder_destroy(self.raw.as_ptr()) };
    }
}

pub struct Decoder {
    raw: NonNull<RawDecoder>,
    frames: c_int,
    samples: Vec<f32>,
}

// Safe: as the encoder.
unsafe impl Send for Decoder {}

impl Decoder {
    pub fn new(profile: SoundProfile) -> Option<Self> {
        let mut error = 0;
        // Safe: as the encoder.
        let raw = unsafe { opus_decoder_create(SOUND_RATE as i32, profile.channels() as c_int, &mut error) };
        let samples = vec![0.0; profile.frames() * profile.channels()];
        Some(Self { raw: NonNull::new(raw)?, frames: profile.frames() as c_int, samples })
    }

    /// A packet's samples, interleaved. One that never came, or that can't be read, sounds as the sound before it most
    /// likely went on, which fades out by itself where many are missing.
    pub fn decode(&mut self, packet: Option<&[u8]>) -> &[f32] {
        if !packet.is_some_and(|packet| self.fill(packet)) && !self.fill(&[]) {
            self.samples.fill(0.0);
        }
        &self.samples
    }

    /// Starts afresh, as at a new run after silence.
    pub fn reset(&mut self) {
        // Safe: the request takes nothing.
        unsafe { opus_decoder_ctl(self.raw.as_ptr(), RESET_STATE) };
    }

    // Whether a packet's time was filled whole: with none, by what was most likely there.
    fn fill(&mut self, packet: &[u8]) -> bool {
        let data = if packet.is_empty() { null() } else { packet.as_ptr() };
        // Safe: it reads the packet alone, and writes at most a packet's frames, which there is room for.
        let made = unsafe {
            let (raw, samples) = (self.raw.as_ptr(), self.samples.as_mut_ptr());
            opus_decode_float(raw, data, packet.len() as i32, samples, self.frames, 0)
        };
        made == self.frames
    }
}

impl Drop for Decoder {
    fn drop(&mut self) {
        // Safe: it is this one's alone.
        unsafe { opus_decoder_destroy(self.raw.as_ptr()) };
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const PROFILES: [SoundProfile; 5] = [
        SoundProfile::Local,
        SoundProfile::Tailnet,
        SoundProfile::PoorPath,
        SoundProfile::Cellular,
        SoundProfile::LowData,
    ];

    fn tone(profile: SoundProfile, packets: usize) -> Vec<f32> {
        let frames = profile.frames() * packets;
        let at = |frame: usize| (frame as f32 * std::f32::consts::TAU * 440.0 / 48_000.0).sin() * 0.2;
        (0..frames).flat_map(|frame| vec![at(frame); profile.channels()]).collect()
    }

    #[test]
    fn the_cookie_is_the_one_apples_encoder_gives() {
        // Its own bytes for 10 ms packets in stereo, from `Tests/EchoViewerTests/Sound/HearingTests.swift`.
        let apples = [
            0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0xBB, 0x80, 0x00, 0x00, 0x01, 0xE0, 0xFF, 0xFF, 0xFC, 0x18, 0x00, 0x00,
            0x00, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
        ];
        assert_eq!(cookie(SoundProfile::Local), apples);
        assert!(PROFILES.into_iter().all(|profile| cookie(profile).len() == apples.len()));
    }

    #[test]
    fn every_profiles_packets_fit_a_datagram_and_sound_as_what_went_in() {
        for profile in PROFILES {
            let (mut encoder, mut decoder) = (Encoder::new(profile).unwrap(), Decoder::new(profile).unwrap());
            let (sent, mut bytes, mut heard) = (tone(profile, 50), 0, Vec::new());
            for samples in sent.chunks(profile.frames() * profile.channels()) {
                let packet = encoder.encode(samples).unwrap();
                assert!(packet.len() <= SOUND_OPUS_MAX);
                bytes += packet.len();
                heard.extend_from_slice(decoder.decode(Some(&packet)));
            }
            let loudness = |samples: &[f32]| (samples.iter().map(|s| s * s).sum::<f32>() / samples.len() as f32).sqrt();
            let half = sent.len() / 2;
            let (went, came) = (loudness(&sent[half..]), loudness(&heard[half..]));
            assert!((came / went - 1.0).abs() < 0.05, "{profile:?}: {came} for {went}");
            let lasted = 50.0 * profile.frames() as f32 / SOUND_RATE as f32;
            assert!(bytes as f32 * 8.0 / lasted < profile.bit_rate() as f32 * 1.3, "{profile:?}: {bytes} bytes");
        }
    }

    #[test]
    fn a_packet_of_another_length_or_none_costs_its_time_and_no_more() {
        let profile = SoundProfile::Tailnet;
        let mut decoder = Decoder::new(profile).unwrap();
        let short = Encoder::new(SoundProfile::Local).unwrap().encode(&tone(SoundProfile::Local, 1)).unwrap();
        for packet in [None, Some(&short[..]), Some(&[0xFF; 40][..])] {
            assert_eq!(decoder.decode(packet).len(), profile.frames() * profile.channels());
        }
    }
}
