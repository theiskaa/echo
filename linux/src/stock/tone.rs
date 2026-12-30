//! The tone that sound is checked with: 440 Hz at a quarter of the loudest.

use crate::sound::{Stream, Way};
use anyhow::{Context, Result};
use std::path::Path;
use std::time::Duration;

/// How loud the tone of 440 Hz in sound is, of one channel, and how much in the worst 10 ms isn't it, against the tone.
/// The tone is taken for one wave in every so many samples: in all of them, one lost or doubled anywhere shows.
pub fn tone_in(sound: &[f64], one_wave: usize) -> (f64, f64) {
    let (mut least, mut rest) = (f64::MAX, 0.0_f64);
    for stretch in sound.chunks(one_wave.min(sound.len()).max(1)).filter(|stretch| stretch.len() >= 480) {
        // The sine and the cosine that together are nearest to it.
        let [mut ss, mut cc, mut sc, mut xs, mut xc] = [0.0; 5];
        for (at, sample) in stretch.iter().enumerate() {
            let (s, c) = wave(at);
            (ss, cc, sc, xs, xc) = (ss + s * s, cc + c * c, sc + s * c, xs + sample * s, xc + sample * c);
        }
        let apart = ss * cc - sc * sc;
        let (sine, cosine) = ((xs * cc - xc * sc) / apart, (xc * ss - xs * sc) / apart);
        least = least.min(sine.hypot(cosine));
        for (block, samples) in stretch.chunks(480).enumerate() {
            let off = samples.iter().enumerate().map(|(at, sample)| {
                let (s, c) = wave(block * 480 + at);
                (sample - sine * s - cosine * c).powi(2)
            });
            rest = rest.max((off.sum::<f64>() / samples.len() as f64).sqrt());
        }
    }
    (least, rest / (least / std::f64::consts::SQRT_2))
}

/// The tone at one of its samples: its sine and its cosine.
fn wave(at: usize) -> (f64, f64) {
    (at as f64 * std::f64::consts::TAU * 440.0 / 48_000.0).sin_cos()
}

/// (scratch) Plays a tone of 440 Hz as another computer's sound is played, for a second as it is and for two at a speed.
pub fn play(speed: f64) -> Result<()> {
    let mut at = 0;
    let fills = move |chunk: &mut [f32], _| {
        for frame in chunk.chunks_mut(2) {
            frame.fill((0.25 * wave(at).0) as f32);
            at += 1;
        }
        if at < 48_000 { 1.0 } else { speed }
    };
    let _playing = Stream::open(Way::Plays, 2, "Tone", fills, || ()).context("PipeWire has no speaker")?;
    std::thread::sleep(Duration::from_secs(3));
    Ok(())
}

/// (scratch) Says as JSON what tone was recorded in a file of 48 kHz floats in stereo: from when and how long, in
/// seconds, how loud, what percentage of the worst 10 ms isn't it, for how many milliseconds it was silent, how many
/// millionths its last second was too high, and how far, in millionths of its loudness, a sample was from where the two
/// beside it say it is: a tone has none, at any pitch, and a click is one.
pub fn say(file: &Path) -> Result<()> {
    let bytes = std::fs::read(file)?;
    let left = |&[a, b, c, d, ..]: &[u8; 8]| f64::from(f32::from_le_bytes([a, b, c, d]));
    let left: Vec<f64> = bytes.as_chunks().0.iter().map(left).collect();
    let loud = |sample: &f64| sample.abs() > 0.01;
    let (Some(from), Some(to)) = (left.iter().position(loud), left.iter().rposition(loud)) else {
        println!("null");
        return Ok(());
    };
    let sound = &left[from..=to];
    // Where nothing is heard for as long as a wave takes to come round, the tone was broken.
    let gaps = sound.chunks(110).filter(|wave| !wave.iter().any(loud)).count();
    let edge = 2400.min(sound.len() / 2);
    let sound = &sound[edge..sound.len() - edge];
    // The speaker follows the other computer's clock, so it is one wave only in short stretches.
    let (level, rest) = tone_in(sound, 480);
    let next = 2.0 * wave(1).1;
    let steps = sound.windows(3).map(|three| (three[0] + three[2] - next * three[1]).abs());
    let step = steps.fold(0.0, f64::max) / level * 1e6;
    // Where in its wave the tone is, against one that never strays, in a tenth of a second from a place.
    let phase = |from: usize| {
        let stretch = sound.iter().enumerate().skip(from).take(4_800);
        let (sine, cosine) = stretch.fold((0.0, 0.0), |(sine, cosine), (at, sample)| {
            let (s, c) = wave(at);
            (sine + sample * s, cosine + sample * c)
        });
        cosine.atan2(sine)
    };
    let end = sound.len().saturating_sub(4_800);
    let strays = phase(end) - phase(end.saturating_sub(43_200));
    let turns = (strays / std::f64::consts::TAU + 0.5).rem_euclid(1.0) - 0.5;
    let off = turns / (440.0 * 0.9) * 1e6;
    let round = |number: f64| (number * 1000.0).round() / 1000.0;
    println!(
        "{}",
        serde_json::json!({ "seconds": round((to - from) as f64 / 48e3), "from": round(from as f64 / 48e3),
            "level": round(level), "else": round(rest * 100.0), "silent": gaps * 110 / 48, "high": off.round(),
            "step": step.round() })
    );
    Ok(())
}
