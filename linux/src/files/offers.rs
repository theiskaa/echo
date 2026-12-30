//! What the device may fetch of what is copied here: `Offers`. One offer stands at a time, a newer copy taking its
//! place, and each is good for one fetch, however that ends.

use super::send::Offered;
use crate::wire::{ControlMessage, DragItem};
use std::path::PathBuf;
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};

#[derive(Default)]
pub struct Offers {
    state: Mutex<State>,
}

/// What is offered.
#[derive(Clone)]
pub enum Standing {
    Copy(Arc<Offered>),
    /// Dragged out of the picture, and looked through only once it is fetched, so that it is offered at once.
    Drag(Vec<PathBuf>),
}

#[derive(Default)]
struct State {
    // How many there have been. The last one's number is this.
    count: u32,
    standing: Option<Standing>,
    // Whether the last offer is still of what was copied last, here or by the device.
    is_newest: bool,
    goes_again: bool,
}

impl Offers {
    fn state(&self) -> MutexGuard<'_, State> {
        self.state.lock().unwrap_or_else(PoisonError::into_inner)
    }

    /// How many offers there have been.
    pub fn count(&self) -> u32 {
        self.state().count
    }

    /// Makes a copy the one offered: the word that tells the device. None when there were more than so many offers
    /// `before`: files were dragged out while the copy was looked through, and those stay.
    pub fn stand(&self, offered: Offered, before: u32) -> Option<ControlMessage> {
        let mut state = self.state();
        if state.count != before {
            return None;
        }
        let offer = offered.offer();
        let count = state.count + 1;
        let standing = Some(Standing::Copy(Arc::new(offered)));
        *state = State { count, standing, is_newest: true, goes_again: false };
        Some(ControlMessage::FilesOffered {
            id: count,
            purpose: offer.purpose,
            items: offer.items,
            bytes: offer.bytes,
            name: offer.name,
        })
    }

    /// Makes files dragged out of the picture what is offered: the word that tells the device.
    pub fn stand_drag(&self, files: Vec<PathBuf>, items: Vec<DragItem>) -> ControlMessage {
        let mut state = self.state();
        state.count += 1;
        // A copy nobody fetched yet gives way, and is offered again.
        state.goes_again |= state.is_newest && matches!(state.standing, Some(Standing::Copy(_)));
        (state.standing, state.is_newest) = (Some(Standing::Drag(files)), false);
        ControlMessage::DragOffered { id: state.count, items }
    }

    /// Something newer was copied here than the offers there were `before`, and isn't offered.
    pub fn withdraw(&self, before: u32) {
        let mut state = self.state();
        if state.count == before {
            state.standing = None;
        }
        (state.is_newest, state.goes_again) = (false, false);
    }

    /// The device gave a copy of its own. What stands may still be fetched, but isn't offered again.
    pub fn passed(&self) {
        let mut state = self.state();
        (state.is_newest, state.goes_again) = (false, false);
    }

    /// What was offered under this number, if it still stands.
    pub fn take(&self, id: u32) -> Option<Standing> {
        let mut state = self.state();
        if state.count == id { state.standing.take() } else { None }
    }

    /// This computer was locked before what was offered so was all there: it goes at the next let go, unless something
    /// newer was copied since.
    pub fn again(&self, id: u32) {
        let mut state = self.state();
        state.goes_again |= state.is_newest && state.count == id;
    }

    /// Whether what was offered last is to be offered again, asked once.
    pub fn goes_again(&self) -> bool {
        std::mem::take(&mut self.state().goes_again)
    }
}

#[cfg(test)]
mod tests {
    use super::super::walk::Walk;
    use super::*;
    use crate::wire::FilePurpose;

    fn picture() -> Offered {
        Offered { purpose: FilePurpose::PastedPicture, at: (0, 0), walk: Walk::picture(vec![1]) }
    }

    #[test]
    fn an_offer_is_good_for_one_fetch_until_a_newer_one_stands() {
        let offers = Offers::default();
        let stand = || offers.stand(picture(), offers.count()).unwrap();
        assert!(matches!(stand(), ControlMessage::FilesOffered { id: 1, items: 1, bytes: 1, .. }));
        assert!(matches!(stand(), ControlMessage::FilesOffered { id: 2, .. }));
        assert!(offers.take(1).is_none());
        assert!(offers.take(2).is_some());
        assert!(offers.take(2).is_none());
        stand();
        offers.withdraw(3);
        assert!(offers.take(3).is_none());
        // A drag is counted with the copies, and takes their place, also of one still being looked through.
        stand();
        assert!(matches!(offers.stand_drag(Vec::new(), Vec::new()), ControlMessage::DragOffered { id: 5, .. }));
        assert!(offers.take(4).is_none());
        assert!(offers.stand(picture(), 4).is_none());
        offers.withdraw(4);
        assert!(matches!(offers.take(5), Some(Standing::Drag(_))));
        assert!(!offers.goes_again());
        // One that was offered and not fetched goes again after a drag took its place.
        stand();
        offers.stand_drag(Vec::new(), Vec::new());
        assert!(offers.goes_again());
    }

    #[test]
    fn what_a_lock_stopped_goes_again_unless_something_newer_was_copied() {
        let offers = Offers::default();
        offers.stand(picture(), 0);
        offers.again(1);
        assert!(offers.goes_again());
        assert!(!offers.goes_again());
        let newer: [fn(&Offers); 3] =
            [Offers::passed, |offers| offers.withdraw(1), |offers| drop(offers.stand(picture(), 1))];
        for newer in newer {
            let offers = Offers::default();
            offers.stand(picture(), 0);
            newer(&offers);
            offers.again(1);
            assert!(!offers.goes_again());
        }
    }
}
