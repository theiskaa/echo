//! Hearing another computer: asked for by a press, set up in two steps, and played as it comes. The rules are
//! `SoundAsk` and `Hearing` in `Sources/EchoViewer/Sound`.

use super::jitter::Jitter;
use super::opus::Decoder;
use super::playout::Playout;
use super::queue::{Piece, Queue};
use super::stream::{Stream, Way};
use crate::wire::{ControlMessage, SOUND_RATE, SoundAnswer, SoundPacket, SoundProfile, SoundSetup};
use quinn::Connection;
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};
use std::time::{Duration, Instant};
use tokio::sync::mpsc;
use tracing::{info, warn};

/// How long the other computer's word is waited for: an answer takes a round trip and making an encoder. As on a Mac.
const ANSWERS: Duration = Duration::from_secs(2);
/// The same for the word that sound goes, as macOS may take seconds to start recording it.
const STARTS: Duration = Duration::from_secs(12);
/// A link whose round trip is under this is asked for more, in packets of 10 ms: a cable's takes under a millisecond.
/// Another's packets come bunched, and half as many are asked for. The shorter ones aren't heard sooner, 92 to 111 ms
/// after they were played against 86 to 99 on loopback: what they bring is 96 kb/s instead of 80, as between Macs. Not
/// measured on Wi-Fi.
const NEAR: Duration = Duration::from_millis(2);
/// How long a speaker plays on once it is hushed: more than PipeWire takes at once by default, 21 ms, twice over.
const HUSHES: Duration = Duration::from_millis(100);
/// About how many bytes a packet takes beyond its sound: Echo's 21, then QUIC's, UDP's and IP's. Counted from the
/// formats.
const PACKET_BYTES: u64 = 80;

/// Where the person's wish to hear the other computer stands. Every visit starts off.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Standing {
    #[default]
    Off,
    /// Asked for, and not yet playing.
    Starting,
    /// The person at the other computer is asked whether this one may hear it.
    Asking,
    On,
    /// The other computer can't send its sound.
    Unavailable,
    /// This computer has nothing to play it on.
    CantPlay,
    /// The other computer doesn't let this one hear it now, as while it is locked.
    Denied,
}

impl Standing {
    /// Whether the wish stands: a press then ends it.
    pub fn is_active(self) -> bool {
        matches!(self, Self::Starting | Self::Asking | Self::On)
    }
}

pub enum Event {
    /// The person here pressed to hear the other computer, or to stop.
    Pressed(bool),
    /// The other computer welcomed this one again, so it knows of sound: one from before would end the visit if asked.
    Welcomed,
    Answered {
        request: u32,
        answer: SoundAnswer,
    },
}

/// What was asked, and what may follow.
#[derive(Default)]
struct Asked {
    welcomed: bool,
    standing: Standing,
    // The newest ask, and the highest setup there has been: an earlier one's packets never play for a later.
    request: u32,
    highest: u32,
    profile: Option<SoundProfile>,
    // The setup made for this ask, whose packets play.
    epoch: Option<u32>,
    // Until when the other computer's next word is waited for.
    until: Option<Instant>,
}

impl Asked {
    fn press(&mut self, profile: SoundProfile, now: Instant) -> Option<ControlMessage> {
        if self.standing.is_active() {
            return None;
        }
        if !self.welcomed {
            self.standing = Standing::Unavailable;
            return None;
        }
        (self.standing, self.epoch, self.until) = (Standing::Starting, None, Some(now + ANSWERS));
        Some(self.ask(Some(profile)))
    }

    /// Ends the wish. The other computer is told so even where it ended it: it takes the next press for a new one then.
    fn end(&mut self, standing: Standing) -> Option<ControlMessage> {
        if !self.standing.is_active() {
            return None;
        }
        (self.standing, self.epoch, self.until) = (standing, None, None);
        Some(self.ask(None))
    }

    fn ask(&mut self, profile: Option<SoundProfile>) -> ControlMessage {
        self.request += 1;
        self.profile = profile;
        ControlMessage::SoundWanted { request: self.request, profile }
    }

    /// Whether a setup answers the newest ask, the first to: it costs no more than was asked for, by a number of its
    /// own. None where it isn't to be looked at.
    fn takes(&mut self, request: u32, setup: &SoundSetup) -> Option<bool> {
        let asked = self.profile.filter(|_| request == self.request && self.epoch.is_none())?;
        let right = setup.epoch > self.highest && setup.profile.costs_no_more_than(asked);
        self.highest = self.highest.max(setup.epoch);
        self.until = None;
        Some(right)
    }

    fn ready(&mut self, epoch: u32, now: Instant) -> ControlMessage {
        (self.standing, self.epoch, self.until) = (Standing::Starting, Some(epoch), Some(now + STARTS));
        ControlMessage::SoundReady { request: self.request, epoch }
    }

    fn answered(&mut self, request: u32, answer: &SoundAnswer) -> Option<ControlMessage> {
        if request != self.request || self.profile.is_none() {
            return None;
        }
        match answer {
            SoundAnswer::Asking if self.epoch.is_none() => {
                (self.standing, self.until) = (Standing::Asking, None);
                None
            }
            SoundAnswer::Listening if self.epoch.is_some() => {
                (self.standing, self.until) = (Standing::On, None);
                None
            }
            SoundAnswer::Off | SoundAnswer::Stopped => self.end(Standing::Off),
            SoundAnswer::Denied => self.end(Standing::Denied),
            SoundAnswer::Unavailable => self.end(Standing::Unavailable),
            SoundAnswer::Asking | SoundAnswer::Listening | SoundAnswer::Configured(_) => None,
        }
    }
}

/// One visit's sound.
pub struct Hearing {
    /// The other computer.
    pub name: String,
    pub connection: Connection,
    pub say: mpsc::UnboundedSender<ControlMessage>,
    /// Told where the wish stands each time that may have changed, and about how many bytes an hour of what plays
    /// takes.
    pub stands: Box<dyn Fn(Standing, Option<u64>) + Send + Sync>,
}

impl Hearing {
    pub async fn serve(self, mut events: mpsc::UnboundedReceiver<Event>) {
        let (goes, mut gone) = mpsc::unbounded_channel::<u32>();
        let mut asked = Asked::default();
        let mut playing = None::<Playing>;
        loop {
            let missing = playing.as_ref().and_then(|playing| playing.queue.deadline());
            let said = tokio::select! {
                event = events.recv() => match event {
                    None => break,
                    Some(Event::Welcomed) => {
                        asked.welcomed = true;
                        continue;
                    }
                    Some(Event::Pressed(true)) => {
                        let near = self.connection.rtt() < NEAR;
                        asked.press(if near { SoundProfile::Local } else { SoundProfile::Tailnet }, Instant::now())
                    }
                    Some(Event::Pressed(false)) => asked.end(Standing::Off),
                    Some(Event::Answered { request, answer: SoundAnswer::Configured(setup) }) => {
                        let Some(right) = asked.takes(request, &setup) else { continue };
                        if right {
                            playing = Playing::prepare(&setup, self.name.clone(), goes.clone()).await;
                        }
                        match &playing {
                            Some(_) => Some(asked.ready(setup.epoch, Instant::now())),
                            None => asked.end(if right { Standing::CantPlay } else { Standing::Unavailable }),
                        }
                    }
                    Some(Event::Answered { request, answer }) => asked.answered(request, &answer),
                },
                Ok(datagram) = self.connection.read_datagram() => {
                    if let (Some(playing), Ok(packet)) = (&mut playing, SoundPacket::decode(&datagram)) {
                        playing.take(packet);
                    }
                    continue;
                }
                () = at(missing) => {
                    if let Some(playing) = &mut playing {
                        let due = playing.queue.due(Instant::now());
                        playing.play(due);
                    }
                    continue;
                }
                () = at(asked.until) => asked.end(Standing::Unavailable),
                // The speaker went, as when PipeWire stopped.
                Some(epoch) = gone.recv() => {
                    if asked.epoch != Some(epoch) {
                        continue;
                    }
                    asked.end(Standing::Off)
                }
            };
            if asked.epoch.is_none()
                && let Some(playing) = playing.take()
            {
                playing.hush();
            }
            if let Some(message) = said {
                let _ = self.say.send(message);
            }
            let hourly = |profile: SoundProfile| {
                let packets = u64::from(SOUND_RATE) / profile.frames() as u64;
                (u64::from(profile.bit_rate()) / 8 + packets * PACKET_BYTES) * 3600
            };
            let profile = playing.as_ref().map(|playing| playing.profile).filter(|_| asked.standing == Standing::On);
            (self.stands)(asked.standing, profile.map(hourly));
        }
        if let Some(playing) = playing {
            playing.hush();
        }
    }
}

async fn at(time: Option<Instant>) {
    match time {
        Some(time) => tokio::time::sleep_until(time.into()).await,
        None => std::future::pending().await,
    }
}

/// What plays one setup: its packets are put in order and decoded as they come, and the speaker takes them on its own
/// clock.
struct Playing {
    profile: SoundProfile,
    queue: Queue,
    decoder: Decoder,
    jitter: Jitter,
    playout: Arc<Mutex<Playout>>,
    stream: Stream,
    arrived: usize,
    missing: usize,
}

fn lock(playout: &Mutex<Playout>) -> MutexGuard<'_, Playout> {
    playout.lock().unwrap_or_else(PoisonError::into_inner)
}

impl Playing {
    async fn prepare(setup: &SoundSetup, name: String, gone: mpsc::UnboundedSender<u32>) -> Option<Self> {
        let (epoch, profile) = (setup.epoch, setup.profile);
        let jitter = Jitter::new(profile.frames(), Instant::now());
        let playout = Arc::new(Mutex::new(Playout::new(profile.channels(), jitter.aim(0))));
        let plays = playout.clone();
        let opens = move || {
            let fills = move |chunk: &mut [f32], _| lock(&plays).pull(chunk);
            let ended = move || {
                let _ = gone.send(epoch);
            };
            Stream::open(Way::Plays, profile.channels(), &name, fills, ended)
        };
        let Some(stream) = tokio::task::spawn_blocking(opens).await.ok().flatten() else {
            warn!("PipeWire has no speaker to play sound on");
            return None;
        };
        let (queue, decoder) = (Queue::new(epoch, profile), Decoder::new(profile)?);
        Some(Self { profile, queue, decoder, jitter, playout, stream, arrived: 0, missing: 0 })
    }

    fn take(&mut self, packet: SoundPacket) {
        let now = Instant::now();
        self.arrived += 1;
        let (played, quiet, dropped) = (packet.first_sample, packet.is_quiet(), self.queue.dropped);
        let ready = self.queue.put(packet, now);
        // Only sound the queue took counts for how unevenly it comes: not a copy, an old run or a quiet mark.
        if !quiet && self.queue.dropped == dropped {
            self.jitter.arrived(played, now);
        }
        self.play(ready);
    }

    fn play(&mut self, pieces: Vec<Piece>) {
        let missing = pieces.iter().filter(|piece| **piece == Piece::Missing).count();
        if missing > 0 {
            self.missing += missing;
            self.jitter.missed(missing, Instant::now());
        }
        {
            let mut playout = lock(&self.playout);
            let aim = self.jitter.aim(playout.at_once);
            playout.aim(aim);
        }
        for piece in pieces {
            // Decoded before the speaker is kept waiting for it.
            let samples = match &piece {
                Piece::Sound(opus) => self.decoder.decode(Some(opus)),
                Piece::Missing => self.decoder.decode(None),
                Piece::Quiet => {
                    lock(&self.playout).end();
                    self.decoder.reset();
                    continue;
                }
            };
            lock(&self.playout).push(samples);
        }
    }

    // Cut off in the middle of a wave it would click: it fades out, and its stream goes after.
    fn hush(self) {
        let (dry, cut) = {
            let mut playout = lock(&self.playout);
            playout.hush();
            (playout.dry, playout.trimmed / super::MILLISECOND)
        };
        let (arrived, dropped, missing) = (self.arrived, self.queue.dropped, self.missing);
        info!("Heard {arrived} packets, {dropped} dropped, {missing} missing; ran dry {dry} times, {cut} ms cut");
        tokio::spawn(async move {
            tokio::time::sleep(HUSHES).await;
            drop(self.stream);
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn setup(epoch: u32, profile: SoundProfile) -> SoundSetup {
        SoundSetup { epoch, profile, cookie: vec![1] }
    }

    // One that was welcomed again and pressed to hear, with when it was.
    fn pressed() -> (Asked, Instant) {
        let (mut asked, now) = (Asked { welcomed: true, ..Asked::default() }, Instant::now());
        let wanted = ControlMessage::SoundWanted { request: 1, profile: Some(SoundProfile::Tailnet) };
        assert_eq!(asked.press(SoundProfile::Tailnet, now), Some(wanted));
        assert_eq!((asked.standing, asked.until), (Standing::Starting, Some(now + ANSWERS)));
        (asked, now)
    }

    const NONE: fn(u32) -> Option<ControlMessage> =
        |request| Some(ControlMessage::SoundWanted { request, profile: None });

    #[test]
    fn a_computer_that_doesnt_know_of_sound_is_never_asked() {
        let mut asked = Asked::default();
        assert_eq!(asked.press(SoundProfile::Tailnet, Instant::now()), None);
        assert_eq!(asked.standing, Standing::Unavailable);
        assert_eq!(asked.end(Standing::Off), None);
    }

    #[test]
    fn it_goes_by_two_steps_and_a_second_press_ends_it() {
        let (mut asked, now) = pressed();
        assert_eq!(asked.press(SoundProfile::Local, now), None, "one that stands isn't asked again");
        assert_eq!(asked.answered(1, &SoundAnswer::Listening), None);
        assert_eq!(asked.standing, Standing::Starting, "nothing was set up yet");
        assert_eq!(asked.takes(1, &setup(4, SoundProfile::PoorPath)), Some(true));
        assert_eq!(asked.until, None, "making it ready takes the time it takes");
        assert_eq!(asked.ready(4, now), ControlMessage::SoundReady { request: 1, epoch: 4 });
        assert_eq!(asked.until, Some(now + STARTS));
        asked.answered(1, &SoundAnswer::Listening);
        assert_eq!((asked.standing, asked.until), (Standing::On, None));
        assert_eq!(asked.end(Standing::Off), NONE(2));
        assert_eq!((asked.standing, asked.epoch), (Standing::Off, None));
        assert_eq!(asked.end(Standing::Off), None);
    }

    #[test]
    fn a_setup_is_taken_once_by_a_new_number_and_only_if_it_costs_no_more_than_was_asked() {
        let (mut asked, now) = pressed();
        assert_eq!(asked.takes(2, &setup(4, SoundProfile::Tailnet)), None, "for another ask");
        assert_eq!(asked.takes(1, &setup(4, SoundProfile::Local)), Some(false), "costlier");
        assert_eq!(asked.takes(1, &setup(5, SoundProfile::Tailnet)), Some(true));
        asked.ready(5, now);
        assert_eq!(asked.takes(1, &setup(6, SoundProfile::Tailnet)), None, "a second one");
        asked.end(Standing::Off);
        assert_eq!(asked.takes(2, &setup(7, SoundProfile::Tailnet)), None, "after it was stopped");
        asked.press(SoundProfile::Tailnet, now);
        assert_eq!(asked.takes(3, &setup(5, SoundProfile::Tailnet)), Some(false), "by an old number");
    }

    #[test]
    fn the_person_there_is_waited_for_as_long_as_they_take() {
        let (mut asked, _) = pressed();
        assert_eq!(asked.answered(1, &SoundAnswer::Asking), None);
        assert_eq!((asked.standing, asked.until), (Standing::Asking, None));
        assert!(asked.standing.is_active());
        assert_eq!(asked.takes(1, &setup(1, SoundProfile::Tailnet)), Some(true));
    }

    #[test]
    fn ended_there_it_is_said_to_be_over_so_the_next_press_is_a_new_one() {
        let ends = [
            (SoundAnswer::Stopped, Standing::Off),
            (SoundAnswer::Off, Standing::Off),
            (SoundAnswer::Denied, Standing::Denied),
            (SoundAnswer::Unavailable, Standing::Unavailable),
        ];
        for (answer, standing) in ends {
            let (mut asked, now) = pressed();
            assert_eq!(asked.answered(7, &answer), None, "an answer to another ask");
            assert_eq!(asked.answered(1, &answer), NONE(2));
            assert_eq!(asked.standing, standing);
            assert_eq!(asked.answered(2, &SoundAnswer::Off), None);
            assert_eq!(asked.standing, standing, "the answer to none changes nothing");
            assert!(asked.press(SoundProfile::Tailnet, now).is_some());
        }
    }
}
