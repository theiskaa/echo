//! What a visit sends of the person's own: the input that controls the other computer, and what is copied here with it.
//! Which copies go and when, and what is let go of as control stops, are decided here.

use super::{InputOutbox, MonoClock, SessionCommand};
use crate::clipboard::{self, Copied, Crossed, Here, Shareable, Why};
use crate::files::bring::Brings;
use crate::files::{Before, Transfers, What};
use crate::wire::{InputMessage, modifiers};
use std::collections::VecDeque;
use std::pin::pin;
use std::sync::{Arc, Mutex, PoisonError};
use std::time::Duration;
use tokio::sync::{mpsc, watch};
use tokio::task::JoinHandle;

/// How long a visit that is left waits for what was copied there last: as long as a Mac waits.
const LAST_COPY: Duration = Duration::from_millis(500);
/// How long ⌘V waits for what was copied here, and what is typed after it with it. Not measured: a program that hands
/// over a large picture has time for it, and files on a disk that no longer answers don't hold the visit up.
const LOOK: Duration = Duration::from_secs(3);

/// The window's commands, and those that came while a ⌘ key waited for a look, which go first.
pub(super) struct Commands {
    pub(super) sent: mpsc::UnboundedReceiver<SessionCommand>,
    pub(super) later: VecDeque<SessionCommand>,
}

pub(super) struct Control {
    pub(super) outbox: Arc<InputOutbox>,
    pub(super) clock: MonoClock,
    pub(super) crossed: Arc<Mutex<Crossed>>,
    pub(super) here: Arc<Here>,
    pub(super) let_goes: Arc<watch::Sender<LetGoes>>,
    /// How many copies were made here as of the newest let go.
    pub(super) at_let_go: Arc<Mutex<Option<u64>>>,
    pub(super) transfers: Arc<Transfers>,
    pub(super) brings: Arc<Brings>,
    /// The modifiers of the last key that went, which the other computer holds for what follows. Locked until what
    /// goes is on its way: a paste that waited would hold down there a modifier let go of in between.
    pub(super) held: Arc<Mutex<u8>>,
    /// Whether anything went since the last let go, and in this visit.
    pub(super) controlled: bool,
    pub(super) has_controlled: bool,
    /// The key of a ⌘V that sent nothing, whose release goes nowhere either.
    pub(super) unsent: Option<u16>,
    /// The look at what goes ahead as control begins.
    pub(super) ahead: Option<JoinHandle<Copied>>,
    /// The let go that waits for what was pasted, with how many copies were made here as it was due.
    pub(super) owed: Option<u64>,
}

impl Control {
    /// The next command: meanwhile what was copied goes ahead, and a let go that waited goes.
    pub(super) async fn next(&mut self, commands: &mut Commands) -> Option<SessionCommand> {
        loop {
            self.has_controlled |= self.controlled;
            if let Some(command) = commands.later.pop_front() {
                return Some(command);
            }
            let (ahead, transfers) = (&mut self.ahead, &self.transfers);
            tokio::select! {
                command = commands.sent.recv() => return command,
                Some(copied) = async { Some(ahead.as_mut()?.await) } => {
                    self.ahead = None;
                    self.controlled |= self.goes_ahead(copied.ok());
                }
                () = transfers.pasted(), if self.owed.is_some() => self.let_go_owed(),
            }
        }
    }

    pub(super) async fn input(&mut self, input: InputMessage, commands: &mut Commands) {
        if input == InputMessage::LetGo {
            (self.unsent, self.ahead, self.controlled) = (None, None, false);
            let since = self.owed.take().unwrap_or_else(|| self.here.made());
            return self.let_go(since, self.has_controlled);
        }
        if let InputMessage::Key { code, down, modifiers, .. } = &input {
            // A shortcut may copy there, which what was copied here before mustn't take the place of: that goes first.
            if modifiers & modifiers::COMMAND != 0
                && let Some(look) = self.ahead.take()
            {
                // No longer than for the last copy: every ⌘ waits here, not only one that pastes.
                let copied = tokio::time::timeout(LAST_COPY, found_here(look, commands)).await;
                self.controlled |= self.goes_ahead(copied.ok().flatten());
            }
            if self.unsent.take_if(|unsent| unsent == code).is_some() && !down {
                return;
            }
        }
        self.controlled = true;
        self.put(input);
    }

    pub(super) fn away(&mut self, ups: Vec<InputMessage>) {
        self.ahead = None;
        if !self.transfers.has_pastes() {
            (self.unsent, self.controlled) = (None, false);
            return self.let_go(self.here.made(), self.has_controlled);
        }
        let v = self.unsent.take();
        let is_v = |up: &InputMessage| matches!(up, InputMessage::Key { code, .. } if Some(*code) == v);
        ups.into_iter().filter(|up| !is_v(up)).for_each(|up| self.put(up));
        self.owed = Some(self.here.made());
    }

    pub(super) fn stays_away(&mut self) {
        self.transfers.cancel_pastes();
        self.let_go_owed();
    }

    pub(super) fn takes(&mut self) {
        // Back before what was pasted got there: it was never let go of.
        self.owed = None;
        self.ahead = Some(look_ahead(&self.let_goes));
    }

    /// Pastes what is copied here, or says why that can't go.
    pub(super) async fn paste(&mut self, code: u16, modifiers: u8, commands: &mut Commands) -> Option<Why> {
        self.ahead = None;
        let copied = found_here(look_here(true), commands).await?;
        let copy = if copied == Copied::Nothing { None } else { self.crosses(&copied) };
        let is_new = copy.is_some();
        self.controlled |= !matches!(copied, Copied::Kept(..)) || !is_new;
        let pastes = match copied {
            Copied::Goes(Shareable::Text(text)) if is_new => {
                InputMessage::Paste { text, code, down: true, modifiers, sent: 0 }
            }
            Copied::Kept(why, _) if is_new => {
                self.unsent = Some(code);
                return Some(why);
            }
            Copied::Goes(Shareable::Files(files)) if is_new => {
                self.send_paste(What::Files(files), code, copy);
                return None;
            }
            Copied::Goes(Shareable::Picture(png)) if is_new => {
                self.send_paste(What::Picture(png), code, copy);
                return None;
            }
            _ => InputMessage::Key { code, down: true, modifiers, sent: 0 },
        };
        if !self.transfers.has_pastes() {
            self.put(pastes);
            return None;
        }
        // Files pasted before it are still on their way. It goes after them, with its V's release and the modifiers
        // held by then; one that pastes what the other computer holds, only once they got there.
        self.unsent = Some(code);
        let (outbox, clock) = (self.outbox.clone(), self.clock.clone());
        let (held, crossed) = (self.held.clone(), self.crossed.clone());
        self.transfers.then(move |before| {
            if before == Before::Stopped {
                crossed.lock().unwrap_or_else(PoisonError::into_inner).missed(copy);
            }
            let goes = before.lets(is_new);
            if goes {
                let held = held.lock().unwrap_or_else(PoisonError::into_inner);
                let up = InputMessage::Key { code, down: false, modifiers: *held, sent: 0 };
                [pastes, up].into_iter().for_each(|input| outbox.push(input.stamp(clock.now_ns())));
            }
            goes
        });
        None
    }

    /// The visit ends: one only watched lets go of nothing. One that controlled does, and what was copied there last
    /// comes back for it.
    pub(super) async fn leaves(&mut self) {
        if self.controlled {
            let since = self.owed.take().unwrap_or_else(|| self.here.made());
            self.let_go(since, false);
        }
        all_answered(&mut self.let_goes.subscribe()).await;
    }

    fn let_go_owed(&mut self) {
        if let Some(since) = self.owed.take() {
            self.controlled = false;
            self.let_go(since, self.has_controlled);
        }
    }

    // With how many copies were made here as control stopped. Files come only in a visit that controlled.
    fn let_go(&self, since: u64, controls: bool) {
        // None of what was pasted lands over what is copied there since.
        self.transfers.cancel_pastes();
        self.let_goes.send_modify(|let_goes| let_goes.sent += 1);
        *self.at_let_go.lock().unwrap_or_else(PoisonError::into_inner) = Some(since);
        if controls {
            self.brings.let_go(since);
        }
        self.put(InputMessage::LetGo);
    }

    fn put(&self, input: InputMessage) {
        let mut held = self.held.lock().unwrap_or_else(PoisonError::into_inner);
        if let InputMessage::Key { modifiers, .. } = &input {
            *held = *modifiers;
        }
        self.outbox.push(input.stamp(self.clock.now_ns()));
    }

    fn crosses(&self, copy: &Copied) -> Option<u64> {
        self.crossed.lock().unwrap_or_else(PoisonError::into_inner).take(copy, self.here.made())
    }

    fn goes_ahead(&self, copied: Option<Copied>) -> bool {
        // It would be covered by the files on their way there, and never go again. The next ⌘V takes it.
        if self.transfers.has_pastes() {
            return false;
        }
        let Some(copied) = copied.filter(|copied| matches!(copied, Copied::Goes(Shareable::Text(_)))) else {
            return false;
        };
        let goes = self.crosses(&copied).is_some();
        if let Copied::Goes(Shareable::Text(text)) = copied
            && goes
        {
            self.put(InputMessage::Clipboard(text));
        }
        goes
    }

    // The other computer pastes files itself, once they are whole there.
    fn send_paste(&mut self, what: What, code: u16, copy: Option<u64>) {
        self.unsent = Some(code);
        let crossed = self.crossed.clone();
        self.transfers.send(what, move |end| {
            if end.pastes_again() {
                crossed.lock().unwrap_or_else(PoisonError::into_inner).missed(copy);
            }
        });
    }
}

/// How many let goes went to the other computer, and how many of them it has answered: what was copied there is on the
/// clipboard here, or there is nothing to come.
#[derive(Clone, Copy, Default)]
pub(super) struct LetGoes {
    pub(super) sent: u32,
    pub(super) answered: u32,
}

impl LetGoes {
    pub(super) fn answered(&mut self, so_many: u32) {
        self.answered = self.answered.max(so_many);
    }
}

// Looks beside the visit: the program it was copied in hands it over itself, in its own time.
fn look_here(with_pictures: bool) -> JoinHandle<Copied> {
    tokio::task::spawn_blocking(move || clipboard::copied(with_pictures))
}

// The look as control begins: after what was copied there last is here, or it would go back over it.
fn look_ahead(let_goes: &watch::Sender<LetGoes>) -> JoinHandle<Copied> {
    let mut answers = let_goes.subscribe();
    tokio::spawn(async move {
        all_answered(&mut answers).await;
        // Only text goes ahead.
        look_here(false).await.unwrap_or(Copied::Nothing)
    })
}

/// Waits until each let go is answered, but no longer than for the last copy.
async fn all_answered(answers: &mut watch::Receiver<LetGoes>) {
    let answered = answers.wait_for(|let_goes| let_goes.answered >= let_goes.sent);
    let _ = tokio::time::timeout(LAST_COPY, answered).await;
}

/// What a look a ⌘ key waits for finds copied here. What is typed after it waits, to go after it, but not a
/// let go or the end of the visit: they drop the look and all that was typed since. What was let up goes all the same
/// where control stops only for a moment, as nothing else lets it up there.
async fn found_here(mut look: JoinHandle<Copied>, commands: &mut Commands) -> Option<Copied> {
    let mut late = pin!(tokio::time::sleep(LOOK));
    loop {
        tokio::select! {
            copied = &mut look => return Some(copied.unwrap_or(Copied::Nothing)),
            () = &mut late => return Some(Copied::Kept(Why::Unreadable, Vec::new())),
            Some(command) = commands.sent.recv() => {
                use SessionCommand::{Away, Disconnect, Input, Paste, TakesControl};
                let ends = matches!(command, Input(InputMessage::LetGo) | Away(_) | Disconnect);
                if ends {
                    use InputMessage::{Click, Key};
                    let is_away = matches!(command, Away(_));
                    commands.later.retain(|command| match command {
                        Input(Key { down: false, .. } | Click { down: false, .. }) => is_away,
                        Input(_) | Paste { .. } | TakesControl => false,
                        _ => true,
                    });
                }
                commands.later.push_back(command);
                if ends {
                    return None;
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn what_was_let_up_as_a_paste_was_looked_at_is_let_up_there_when_control_stops_for_a_moment() {
        let (say, sent) = mpsc::unbounded_channel();
        let mut commands = Commands { sent, later: VecDeque::new() };
        let key = |down| SessionCommand::Input(InputMessage::Key { code: 55, down, modifiers: 0, sent: 0 });
        for command in [key(true), key(false), SessionCommand::Away(Vec::new())] {
            say.send(command).unwrap();
        }
        let look = tokio::spawn(std::future::pending());
        assert!(found_here(look, &mut commands).await.is_none());
        assert!(matches!(
            commands.later.make_contiguous(),
            [SessionCommand::Input(InputMessage::Key { down: false, .. }), SessionCommand::Away(_)]
        ));
    }

    #[tokio::test(start_paused = true)]
    async fn a_look_that_never_ends_holds_what_is_typed_for_a_moment_only() {
        let (_say, sent) = mpsc::unbounded_channel();
        let mut commands = Commands { sent, later: VecDeque::new() };
        let look = tokio::spawn(std::future::pending());
        let copied = found_here(look, &mut commands).await;
        assert!(matches!(copied, Some(Copied::Kept(Why::Unreadable, _))));
    }

    #[tokio::test]
    async fn a_let_go_drops_the_paste_and_what_was_typed_since() {
        let (say, sent) = mpsc::unbounded_channel();
        let mut commands = Commands { sent, later: VecDeque::new() };
        let key = |down| SessionCommand::Input(InputMessage::Key { code: 5, down, modifiers: 0, sent: 0 });
        let let_go = SessionCommand::Input(InputMessage::LetGo);
        for command in [key(true), SessionCommand::RetryPicture, key(false), let_go] {
            say.send(command).unwrap();
        }
        let look = tokio::spawn(std::future::pending());
        assert!(found_here(look, &mut commands).await.is_none());
        assert!(matches!(
            commands.later.make_contiguous(),
            [SessionCommand::RetryPicture, SessionCommand::Input(InputMessage::LetGo)]
        ));
    }

    fn control() -> Control {
        let (here, crossed) = (Here::new(), Arc::default());
        let at_let_go = Arc::default();
        Control {
            outbox: Arc::new(InputOutbox::new()),
            clock: MonoClock::new(),
            brings: Brings::new(here.clone(), Arc::clone(&crossed), None, |_| {}),
            crossed,
            here,
            let_goes: Arc::new(watch::Sender::default()),
            at_let_go,
            transfers: Arc::new(Transfers::idle()),
            held: Arc::default(),
            controlled: true,
            has_controlled: true,
            unsent: None,
            ahead: None,
            owed: None,
        }
    }

    fn went(control: &Control) -> Vec<InputMessage> {
        let mut went = control.outbox.queue.lock().unwrap();
        went.drain(..).map(|input| input.stamp(0)).collect()
    }

    fn up(code: u16) -> InputMessage {
        InputMessage::Key { code, down: false, modifiers: 0, sent: 0 }
    }

    #[test]
    fn control_that_stops_for_a_moment_lets_go_only_once_what_was_pasted_is_there() {
        let mut control = control();
        control.transfers.then(|_| true);
        control.unsent = Some(9);
        control.away(vec![up(55), up(9)]);
        assert_eq!(went(&control), [up(55)], "a V that sent nothing isn't let up there");
        control.stays_away();
        assert_eq!(went(&control), [InputMessage::LetGo]);
        control.stays_away();
        assert_eq!(went(&control), [], "it is let go of once");
    }

    #[test]
    fn with_nothing_pasted_control_that_stops_lets_go_at_once() {
        let mut control = control();
        control.away(vec![up(55)]);
        assert_eq!(went(&control), [InputMessage::LetGo]);
        assert!(!control.controlled && control.owed.is_none());
    }
}
