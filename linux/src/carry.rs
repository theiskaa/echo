//! A press on the picture carried out of it, as the Mac's `PressCarry` and `DragOut`: when the other computer is asked
//! what its drag holds, when a drag of that begins here, and what the other computer is sent as it ends.

use crate::wire::{DragItem, InputMessage, pointer_buttons};

/// How far past the picture's edge, in points, the pointer goes before a press counts as carried out, as
/// `DragOut.margin`: a hand often strays a few points over it.
pub const MARGIN: f64 = 8.0;
// Escape, as macOS numbers its key.
const ESCAPE: u16 = 53;

#[derive(Debug, Default)]
pub enum Carry {
    /// Nothing is pressed, or what is hasn't left the picture.
    #[default]
    Idle,
    /// The other computer was told that the pointer left, and may say what its drag holds.
    Asked,
    /// It did, and a drag of that begins here once the pointer is outside.
    Offered(u32, Vec<DragItem>),
    /// A drag here carries the press.
    Dragging,
}

#[derive(Debug, PartialEq)]
pub enum Step {
    None,
    TellOut,
    /// A drag of what was offered under this number begins.
    Begin(u32, Vec<DragItem>),
}

impl Carry {
    /// The left button went down on the picture.
    pub fn pressed(&mut self) {
        *self = Self::Idle;
    }

    /// The press moved, or what it holds was offered.
    pub fn moved(&mut self, is_out: bool) -> Step {
        match std::mem::take(self) {
            Self::Idle if is_out => {
                *self = Self::Asked;
                Step::TellOut
            }
            Self::Offered(id, items) if is_out => {
                *self = Self::Dragging;
                Step::Begin(id, items)
            }
            other => {
                *self = other;
                Step::None
            }
        }
    }

    /// The other computer said what its drag holds. It says so once a press, so what comes to one that didn't ask was
    /// for a press before.
    pub fn offered(&mut self, id: u32, items: Vec<DragItem>) {
        if matches!(self, Self::Asked) {
            *self = Self::Offered(id, items);
        }
    }

    pub fn is_dragging(&self) -> bool {
        matches!(self, Self::Dragging)
    }

    /// The press ended: whether a drag here carried it, and the other computer is still to be told.
    pub fn ended(&mut self) -> bool {
        matches!(std::mem::take(self), Self::Dragging)
    }
}

/// What ends the drag a press began on the other computer: the button comes up where the drag came back to on the
/// picture, or else after Escape cancels it, at the top of the display, where one that Escape doesn't cancel meets the
/// menu bar, and not whatever the pointer passed last.
pub fn ends(back: Option<(u16, u16)>, place: u32) -> Vec<InputMessage> {
    let escape = |down| InputMessage::Key { code: ESCAPE, down, modifiers: 0, sent: 0 };
    let (keys, (x, y)) = match back {
        Some(at) => (Vec::new(), at),
        None => (vec![escape(true), escape(false)], (u16::MAX / 2, 0)),
    };
    let moved = InputMessage::Pointer { x, y, buttons: pointer_buttons::LEFT, sent: 0, place };
    let up = InputMessage::Click { button: 0, down: false, count: 1, x, y, sent: 0, place };
    keys.into_iter().chain([moved, up]).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_press_asks_once_and_is_dragged_here_once_it_is_offered_and_outside() {
        let mut carry = Carry::default();
        assert_eq!(carry.moved(false), Step::None);
        assert_eq!(carry.moved(true), Step::TellOut);
        assert_eq!(carry.moved(true), Step::None);
        carry.offered(7, Vec::new());
        assert_eq!(carry.moved(false), Step::None);
        assert_eq!(carry.moved(true), Step::Begin(7, Vec::new()));
        assert_eq!(carry.moved(true), Step::None);
        assert!(carry.is_dragging() && carry.ended() && !carry.ended());
    }

    #[test]
    fn an_offer_for_a_press_before_begins_nothing() {
        let mut carry = Carry::default();
        carry.moved(true);
        carry.pressed();
        carry.offered(7, Vec::new());
        assert_eq!(carry.moved(true), Step::TellOut);
        assert!(!carry.ended());
    }

    #[test]
    fn a_drag_ends_where_it_came_back_to_or_after_escape_at_the_top() {
        let up = |messages: &[InputMessage]| match messages.last() {
            Some(InputMessage::Click { button: 0, down: false, x, y, place: 3, .. }) => (*x, *y),
            other => panic!("{other:?}"),
        };
        let back = ends(Some((5, 6)), 3);
        assert_eq!((back.len(), up(&back)), (2, (5, 6)));
        let away = ends(None, 3);
        assert_eq!((away.len(), up(&away)), (4, (u16::MAX / 2, 0)));
        assert!(matches!(away[0], InputMessage::Key { code: ESCAPE, down: true, .. }));
        assert!(matches!(away[1], InputMessage::Key { code: ESCAPE, down: false, .. }));
    }
}
