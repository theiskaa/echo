//! Scratch test tool: a viewer with no window. It connects, pairs, asks for a display, acknowledges and decodes
//! every frame, and prints what it measured. Used to check a sharing computer end to end without a person watching.

use crate::decode::HevcDecoder;
use crate::identity::{Identity, default_viewer_name};
use crate::session::MonoClock;
use crate::transport::{EchoLink, recv_control_known, recv_video, send_control, send_input};
use crate::wire::{ControlMessage, InputMessage, Lane};
use anyhow::{Context, Result, bail};
use std::io::Write;
use std::sync::Arc;
use std::sync::atomic::{AtomicI64, AtomicU32, Ordering};
use std::time::{Duration, Instant};

pub struct Options {
    pub target: String,
    pub seconds: u64,
    pub width: u32,
    pub height: u32,
    pub dump: Option<std::path::PathBuf>,
    pub stream: Option<std::path::PathBuf>,
    pub nudge: bool,
    pub decode: bool,
    pub tap: Option<u16>,
}

fn cursor() -> Option<(f64, f64)> {
    let out = std::process::Command::new("hyprctl").arg("cursorpos").output().ok()?;
    let text = String::from_utf8_lossy(&out.stdout);
    let (x, y) = text.trim().split_once(',')?;
    Some((x.trim().parse().ok()?, y.trim().parse().ok()?))
}

// The first monitor's place and size in the layout, in the units `hyprctl cursorpos` reports.
fn monitor() -> Option<(f64, f64, f64, f64)> {
    let out = std::process::Command::new("hyprctl").args(["monitors", "-j"]).output().ok()?;
    let all: serde_json::Value = serde_json::from_slice(&out.stdout).ok()?;
    let first = all.get(0)?;
    let scale = first.get("scale")?.as_f64()?;
    Some((
        first.get("x")?.as_f64()?,
        first.get("y")?.as_f64()?,
        first.get("width")?.as_f64()? / scale,
        first.get("height")?.as_f64()? / scale,
    ))
}

fn summary(name: &str, unit: &str, values: &mut [f64]) {
    if values.is_empty() {
        return println!("  {name}: none");
    }
    values.sort_by(|a, b| a.total_cmp(b));
    let at = |part: f64| values[((values.len() - 1) as f64 * part).round() as usize];
    let mean = values.iter().sum::<f64>() / values.len() as f64;
    println!(
        "  {name}: median {:.2} {unit}, mean {:.2}, p95 {:.2}, max {:.2}",
        at(0.5),
        mean,
        at(0.95),
        at(1.0)
    );
}

pub fn run(options: Options) -> Result<()> {
    let viewer_name = std::env::var("ECHO_VIEWER_NAME").unwrap_or_else(|_| default_viewer_name());
    let identity = Identity::load_or_create(&viewer_name)?;
    let runtime = tokio::runtime::Builder::new_multi_thread().enable_all().build()?;
    runtime.block_on(async move {
        let dialed = Instant::now();
        let mut link = EchoLink::dial(&options.target, &identity, None, Duration::from_secs(5)).await?;
        println!("connected in {:?}; host key {}", dialed.elapsed(), link.peer_key.to_hex());
        let host = link
            .admit(&viewer_name, true, |host, code| async move {
                println!("VIEWER CODE for {host}: {code}");
                std::io::stdout().flush().ok();
                true
            })
            .await?;
        println!("admitted by \"{host}\" after {:?}", dialed.elapsed());

        let EchoLink { connection, mut control_tx, mut control_rx, mut input_tx, mut video_rx, .. } = link;
        let clock = MonoClock::new();
        let longest = Lane::Control.max_body_len();

        let displays = loop {
            match tokio::time::timeout(Duration::from_secs(5), recv_control_known(&mut control_rx, longest)).await?? {
                ControlMessage::Displays(displays) => break displays,
                other => println!("control: {other:?}"),
            }
        };
        println!("displays: {displays:?}");
        let Some(display) = displays.first() else { bail!("no display") };
        let ask = ControlMessage::Viewport {
            display: display.id,
            width: options.width,
            height: options.height,
            region: None,
            ask: 1,
        };
        send_control(&mut control_tx, &ask).await?;
        send_control(&mut control_tx, &ControlMessage::ClockProbe { id: 1, sent: clock.now_ns() }).await?;

        // host clock minus this clock, in nanoseconds
        let offset = Arc::new(AtomicI64::new(i64::MIN));
        let place = Arc::new(AtomicU32::new(0));
        let (heard_offset, heard_place, heard_clock) = (offset.clone(), place.clone(), clock.clone());
        let control = tokio::spawn(async move {
            loop {
                match recv_control_known(&mut control_rx, longest).await {
                    Ok(ControlMessage::ClockReply { sent, received, replied, .. }) => {
                        let now = heard_clock.now_ns() as i64;
                        let (sent, received, replied) = (sent as i64, received as i64, replied as i64);
                        let round_trip = (now - sent) - (replied - received);
                        heard_offset.store(((received - sent) + (replied - now)) / 2, Ordering::Relaxed);
                        println!("clock: round trip {:.3} ms", round_trip as f64 / 1e6);
                    }
                    Ok(ControlMessage::StreamStarted { generation, display, width, height, answers, place, .. }) => {
                        heard_place.store(place, Ordering::Relaxed);
                        println!(
                            "stream started: generation {generation}, display {display}, {width}x{height}, answers {answers}, place {place}"
                        );
                    }
                    Ok(other) => println!("control: {other:?}"),
                    Err(error) => {
                        println!("control lane ended: {error:#}");
                        break;
                    }
                }
            }
        });

        let mut decoder = HevcDecoder::new(4)?;
        let mut stream = match &options.stream {
            Some(path) => Some(std::fs::File::create(path).with_context(|| format!("creating {}", path.display()))?),
            None => None,
        };
        let (mut sizes, mut encode_ms, mut arrive_ms, mut decode_ms, mut gaps) =
            (Vec::new(), Vec::new(), Vec::new(), Vec::new(), Vec::new());
        let (mut keys, mut bytes, mut decoded) = (0u32, 0u64, 0u32);
        let mut first: Option<Instant> = None;
        let mut last: Option<Instant> = None;
        let mut picture = None;
        let deadline = tokio::time::Instant::now() + Duration::from_secs(options.seconds);
        let started = Instant::now();
        let mut nudged = !options.nudge;
        let mut tapped = options.tap.is_none();

        loop {
            let frame = tokio::select! {
                frame = recv_video(&mut video_rx) => frame?,
                _ = tokio::time::sleep_until(deadline) => break,
            };
            let received = clock.now_ns();
            send_input(&mut input_tx, &InputMessage::FrameAck { id: frame.id, received }).await?;
            let now = Instant::now();
            if let Some(before) = last {
                gaps.push(now.duration_since(before).as_secs_f64() * 1e3);
            }
            first.get_or_insert(now);
            last = Some(now);

            let size = frame.units.len() + frame.parameter_sets.iter().map(Vec::len).sum::<usize>();
            bytes += size as u64;
            if frame.is_key_frame() {
                keys += 1;
                let sets: Vec<String> = frame
                    .parameter_sets
                    .iter()
                    .map(|set| format!("type {} ({} bytes)", (set.first().copied().unwrap_or(0) >> 1) & 0x3f, set.len()))
                    .collect();
                println!("key frame {}: {size} bytes, parameter sets: {}", frame.id, sets.join(", "));
            } else {
                sizes.push(size as f64 / 1024.0);
            }
            encode_ms.push(frame.encoded_at.saturating_sub(frame.captured_at) as f64 / 1e6);
            let known = offset.load(Ordering::Relaxed);
            if known != i64::MIN {
                arrive_ms.push((received as i64 + known - frame.captured_at as i64) as f64 / 1e6);
            }

            if let Some(file) = stream.as_mut() {
                for set in &frame.parameter_sets {
                    file.write_all(&[0, 0, 0, 1])?;
                    file.write_all(set)?;
                }
                let mut at = 0;
                while at + 4 <= frame.units.len() {
                    let length = u32::from_be_bytes(frame.units[at..at + 4].try_into().unwrap()) as usize;
                    file.write_all(&[0, 0, 0, 1])?;
                    file.write_all(&frame.units[at + 4..at + 4 + length])?;
                    at += 4 + length;
                }
            }

            if options.decode {
                let began = Instant::now();
                if let Some(made) = decoder.decode(&frame, true)? {
                    decode_ms.push(began.elapsed().as_secs_f64() * 1e3);
                    decoded += 1;
                    picture = Some(made);
                }
            }

            if !nudged && started.elapsed() > Duration::from_millis(1500) {
                nudged = true;
                let place = place.load(Ordering::Relaxed);
                match (cursor(), monitor()) {
                    (Some((cx, cy)), Some((mx, my, mw, mh))) => {
                        let to = |x: f64, y: f64| {
                            (
                                (((x - mx) / mw).clamp(0.0, 1.0) * 65535.0).round() as u16,
                                (((y - my) / mh).clamp(0.0, 1.0) * 65535.0).round() as u16,
                            )
                        };
                        let (dx, dy) = if cx - mx + 60.0 < mw { (60.0, 0.0) } else { (-60.0, 0.0) };
                        let (x, y) = to(cx + dx, cy + dy);
                        send_input(&mut input_tx, &InputMessage::Pointer { x, y, buttons: 0, sent: clock.now_ns(), place })
                            .await?;
                        tokio::time::sleep(Duration::from_millis(120)).await;
                        let moved = cursor();
                        let (x, y) = to(cx, cy);
                        send_input(&mut input_tx, &InputMessage::Pointer { x, y, buttons: 0, sent: clock.now_ns(), place })
                            .await?;
                        tokio::time::sleep(Duration::from_millis(120)).await;
                        println!(
                            "pointer: was ({cx}, {cy}), asked ({}, {}), went to {moved:?}, back at {:?}",
                            cx + dx,
                            cy + dy,
                            cursor()
                        );
                    }
                    other => println!("pointer: couldn't read the cursor or monitor: {other:?}"),
                }
            }
            if let (false, Some(code)) = (tapped, options.tap) {
                if started.elapsed() > Duration::from_millis(2500) {
                    tapped = true;
                    for down in [true, false] {
                        let key = InputMessage::Key { code, down, modifiers: 0, sent: clock.now_ns() };
                        send_input(&mut input_tx, &key).await?;
                        tokio::time::sleep(Duration::from_millis(40)).await;
                    }
                    println!("key: tapped Mac key code {code}");
                }
            }
        }

        let frames = encode_ms.len();
        let span = match (first, last) {
            (Some(first), Some(last)) => last.duration_since(first).as_secs_f64(),
            _ => 0.0,
        };
        println!("\n{frames} frames ({keys} key) in {span:.2} s of picture; {decoded} decoded");
        if span > 0.0 {
            println!(
                "  rate: {:.1} frames a second, {:.2} Mbit/s",
                (frames.saturating_sub(1)) as f64 / span,
                bytes as f64 * 8.0 / span / 1e6
            );
        }
        summary("frame gap", "ms", &mut gaps);
        summary("frame size (not key)", "KiB", &mut sizes);
        summary("host convert+encode", "ms", &mut encode_ms);
        summary("captured to received here", "ms", &mut arrive_ms);
        summary("decode here", "ms", &mut decode_ms);
        println!("  quic: rtt {:?}, {:?}", connection.rtt(), connection.stats().path);

        if let (Some(path), Some(picture)) = (&options.dump, &picture) {
            let mut file = std::fs::File::create(path)?;
            file.write_all(&picture.y)?;
            file.write_all(&picture.u)?;
            file.write_all(&picture.v)?;
            println!(
                "dumped the last picture: {}x{} {:?} full_range={} chroma {}x{} to {}",
                picture.width,
                picture.height,
                picture.format,
                picture.full_range,
                picture.uv_width,
                picture.uv_height,
                path.display()
            );
        }

        send_input(&mut input_tx, &InputMessage::LetGo).await.ok();
        tokio::time::sleep(Duration::from_millis(100)).await;
        connection.close(0u32.into(), b"watch done");
        control.abort();
        tokio::time::sleep(Duration::from_millis(200)).await;
        Ok(())
    })
}
