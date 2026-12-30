//! What a viewer hears of this computer: asked for, let or refused, and sent while it may go. The rules are
//! `SoundGuard`, `SoundDuty` and `HostSession+Sound` in `Sources/EchoHost`.

use super::cut::Cutter;
use super::opus;
use super::stream::{Stream, Way};
use crate::host::Host;
use crate::wire::{ControlMessage, SoundAnswer, SoundProfile, SoundSetup};
use quinn::Connection;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use tokio::sync::{mpsc, watch};
use tracing::{info, warn};

/// How many packets in a row the connection may refuse before sound is unavailable. Not measured: as many as a Mac lets
/// it.
const REFUSED: u32 = 50;

/// What a viewer asks of this computer's sound, and what ends what it hears.
pub enum Ask {
    /// To hear it, in a profile, or to stop. Each takes the place of every one before.
    Wanted { request: u32, profile: Option<SoundProfile> },
    /// It is ready for what was set up.
    Ready { epoch: u32 },
    /// The person here stopped it, or the viewer has gone quiet.
    Stop,
}

/// One session's sound. Nothing is recorded until a viewer that may hear it asks, and it all ends with the session.
pub struct Sounding {
    pub host: Arc<Host>,
    pub session: u64,
    pub viewer: String,
    pub connection: Connection,
    pub say: mpsc::UnboundedSender<ControlMessage>,
    pub locked: Arc<AtomicBool>,
    /// How many times this computer was locked: it may be unlocked again by the time that is looked at.
    pub locks: watch::Receiver<u64>,
    pub may_hear: watch::Receiver<bool>,
}

/// The viewer's asks: which one counts, and what follows it.
#[derive(Default)]
struct Asks {
    newest: u32,
    // Whether what the viewer's person pressed was ended here. Until it says so too, by asking for none, an ask only
    // goes on with that press, as one made again for another network does before the word of its end came.
    over: bool,
}

impl Asks {
    /// Whether an ask is newer than every one before, whose place it then takes.
    fn takes(&mut self, request: u32) -> bool {
        let is_new = request > self.newest;
        self.newest = self.newest.max(request);
        is_new
    }

    /// What follows the newest ask, by whether the viewer may hear this computer now: a profile to set up, or the
    /// answer to it.
    fn follows(&mut self, profile: Option<SoundProfile>, may: bool) -> Result<SoundProfile, SoundAnswer> {
        self.over = profile.is_some() && (self.over || !may);
        match profile {
            None => Err(SoundAnswer::Off),
            Some(_) if !may => Err(SoundAnswer::Denied),
            Some(_) if self.over => Err(SoundAnswer::Stopped),
            Some(profile) => Ok(profile),
        }
    }
}

/// What was set up for the newest ask: it waits for the viewer to be ready, then goes.
enum Setup {
    Waits(Box<Cutter>, SoundProfile),
    Goes(#[expect(dead_code, reason = "it records until it is dropped")] Stream),
}

impl Sounding {
    pub async fn serve(mut self, mut asks: mpsc::UnboundedReceiver<Ask>) {
        let (fails, mut failed) = mpsc::unbounded_channel::<(u32, SoundAnswer)>();
        let mut asked = Asks::default();
        // The newest setup's number.
        let mut epoch = 0;
        let mut setup = None::<Setup>;
        loop {
            let why = tokio::select! {
                ask = asks.recv() => match ask {
                    None => return,
                    Some(Ask::Wanted { request, .. }) if !asked.takes(request) => continue,
                    Some(Ask::Wanted { profile, .. }) => {
                        self.end(&mut setup);
                        // Before it is asked whether this computer is locked, so a lock from now on ends what is set up.
                        self.locks.mark_unchanged();
                        let answer = match asked.follows(profile, self.may()) {
                            Err(answer) => {
                                if answer == SoundAnswer::Denied && !*self.may_hear.borrow() {
                                    self.host.asked_sound(self.session);
                                }
                                answer
                            }
                            Ok(profile) => match self.set_up(epoch + 1, profile) {
                                Some(cutter) => {
                                    epoch += 1;
                                    setup = Some(Setup::Waits(Box::new(cutter), profile));
                                    let cookie = opus::cookie(profile);
                                    SoundAnswer::Configured(SoundSetup { epoch, profile, cookie })
                                }
                                None => SoundAnswer::Unavailable,
                            },
                        };
                        self.answer(asked.newest, answer);
                        continue;
                    }
                    Some(Ask::Ready { epoch: ready }) => {
                        let (cutter, profile) = match setup.take() {
                            Some(Setup::Waits(cutter, profile)) if ready == epoch => (cutter, profile),
                            other => {
                                setup = other;
                                continue;
                            }
                        };
                        let Some(stream) = self.start(cutter, profile, epoch, fails.clone()).await else {
                            self.answer(asked.newest, SoundAnswer::Unavailable);
                            continue;
                        };
                        info!("\"{}\" hears this computer ({profile:?})", self.viewer);
                        setup = Some(Setup::Goes(stream));
                        self.answer(asked.newest, SoundAnswer::Listening);
                        self.host.hears(self.session, true);
                        continue;
                    }
                    Some(Ask::Stop) => SoundAnswer::Stopped,
                },
                () = self.barred(), if setup.is_some() => SoundAnswer::Stopped,
                Some((failed, why)) = failed.recv() => if failed == epoch { why } else { continue },
            };
            if self.end(&mut setup) {
                asked.over = true;
                self.answer(asked.newest, why);
            }
        }
    }

    // Whether the viewer may hear this computer now.
    fn may(&self) -> bool {
        !self.locked.load(Ordering::Relaxed) && *self.may_hear.borrow()
    }

    // Resolves once it may no longer: this computer locked, or the person here said no.
    async fn barred(&mut self) {
        tokio::select! {
            _ = self.locks.changed() => {}
            _ = self.may_hear.wait_for(|may| !*may) => {}
        }
    }

    fn set_up(&self, epoch: u32, profile: SoundProfile) -> Option<Cutter> {
        self.connection.max_datagram_size()?;
        Cutter::new(epoch, profile)
    }

    async fn start(
        &self,
        mut cutter: Box<Cutter>,
        profile: SoundProfile,
        epoch: u32,
        fails: mpsc::UnboundedSender<(u32, SoundAnswer)>,
    ) -> Option<Stream> {
        let (connection, title) = (self.connection.clone(), format!("Sound for {}", self.viewer));
        // Read as each packet goes, not only as the task here comes to it: at a lock not one more does.
        let (locked, may_hear) = (self.locked.clone(), self.may_hear.clone());
        let (ended, mut refused) = (fails.clone(), 0);
        let records = move |played: &mut [f32], at| {
            cutter.take(played, at, &mut |packet| {
                if locked.load(Ordering::Relaxed) || !*may_hear.borrow() {
                    return;
                }
                refused = if connection.send_datagram(packet.encode().into()).is_ok() { 0 } else { refused + 1 };
                if refused == REFUSED {
                    let _ = fails.send((epoch, SoundAnswer::Unavailable));
                }
            });
            1.0
        };
        let ended = move || {
            let _ = ended.send((epoch, SoundAnswer::Stopped));
        };
        let opens = move || Stream::open(Way::Records, profile.channels(), &title, records, ended);
        let stream = tokio::task::spawn_blocking(opens).await.ok().flatten();
        if stream.is_none() {
            warn!("PipeWire doesn't say what this computer plays");
        }
        stream
    }

    // Whether there was anything to end.
    fn end(&self, setup: &mut Option<Setup>) -> bool {
        let ended = setup.take();
        if matches!(ended, Some(Setup::Goes(_))) {
            info!("\"{}\" no longer hears this computer", self.viewer);
            self.host.hears(self.session, false);
        }
        ended.is_some()
    }

    fn answer(&self, request: u32, answer: SoundAnswer) {
        let _ = self.say.send(ControlMessage::SoundState { request, answer });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const WANTED: Option<SoundProfile> = Some(SoundProfile::Tailnet);

    #[test]
    fn only_an_ask_newer_than_every_one_before_counts() {
        let mut asked = Asks::default();
        assert_eq!([2, 2, 1, 3].map(|request| asked.takes(request)), [true, false, false, true]);
    }

    #[test]
    fn an_ask_that_may_not_be_heard_is_denied_and_only_a_new_press_is_heard_once_it_may() {
        let mut asked = Asks::default();
        assert_eq!(asked.follows(WANTED, false), Err(SoundAnswer::Denied));
        assert_eq!(asked.follows(WANTED, true), Err(SoundAnswer::Stopped));
        assert_eq!(asked.follows(None, true), Err(SoundAnswer::Off));
        assert_eq!(asked.follows(WANTED, true), Ok(SoundProfile::Tailnet));
    }

    #[test]
    fn what_was_ended_here_stays_ended_until_the_viewer_asked_for_none() {
        let mut asked = Asks::default();
        assert_eq!(asked.follows(WANTED, true), Ok(SoundProfile::Tailnet));
        assert_eq!(asked.follows(WANTED, true), Ok(SoundProfile::Tailnet), "asked again for another network");
        asked.over = true;
        assert_eq!(asked.follows(WANTED, true), Err(SoundAnswer::Stopped));
        assert_eq!(asked.follows(None, false), Err(SoundAnswer::Off), "stopping needs no leave");
        assert_eq!(asked.follows(WANTED, true), Ok(SoundProfile::Tailnet));
    }
}
