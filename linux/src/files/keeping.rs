//! What is kept of each device's last transfers after its link was cut, for it to ask about or take up as it comes
//! back: `HeldTransfers`.

use super::receive::Receiving;
use super::send::Offered;
use crate::identity::KeyHash;
use crate::wire::{FileMessage, FileOffer};
use std::collections::HashMap;
use std::sync::Arc;
use std::time::Duration;
use tokio::sync::Mutex;
use tokio::task::spawn_blocking;
use tokio::time::{Instant, sleep, timeout};

/// How long it is kept, as `ComeBack.within`: a viewer tries to come back for 120 s, after 5 s of silence.
pub(super) const KEPT: Duration = Duration::from_secs(125);

pub(super) type Held<Of> = HashMap<KeyHash, Kept<Of>>;

pub(super) struct Kept<Of> {
    pub(super) offer: FileOffer,
    pub(super) what: Of,
    pub(super) at: Instant,
}

pub(super) enum What {
    /// How it ended.
    Word(FileMessage),
    /// What came of it.
    Part(Box<Receiving>),
}

/// One of each for every device. Each is locked while a transfer that way is under way, whichever device's it is.
#[derive(Default)]
pub struct Keeping {
    /// What devices sent here.
    pub(super) taken: Arc<Mutex<Held<What>>>,
    /// What they were given from here.
    pub(super) given: Arc<Mutex<Held<Arc<Offered>>>>,
}

impl Keeping {
    /// Drops what is kept for a device that isn't allowed any more. While a transfer is under way, another device's too,
    /// it stays for the two minutes it has: only a device allowed again could take it up.
    pub fn forget(&self, key: &str) {
        if let Ok(mut taken) = self.taken.try_lock() {
            taken.retain(|device, _| device.to_hex() != key);
        }
        if let Ok(mut given) = self.given.try_lock() {
            given.retain(|device, _| device.to_hex() != key);
        }
    }

    /// Drops all of it, giving a transfer under way so long to end.
    pub async fn clear(&self, limit: Duration) {
        if let Ok(mut taken) = timeout(limit, self.taken.lock()).await {
            taken.clear();
        }
        if let Ok(mut given) = timeout(limit, self.given.lock()).await {
            given.clear();
        }
    }
}

/// What a device left when its link was cut, if it began with this offer and its time isn't up.
pub(super) fn take_up<Of>(held: &mut Held<Of>, viewer: KeyHash, offer: &FileOffer) -> Option<Kept<Of>> {
    let is_it = held.get(&viewer).is_some_and(|kept| kept.offer == *offer && kept.at.elapsed() < KEPT);
    is_it.then(|| held.remove(&viewer)).flatten()
}

/// Keeps what came of a transfer, and removes it once its time is up and no transfer is under way.
pub(super) fn keep<Of: Send + 'static>(
    all: &Arc<Mutex<Held<Of>>>,
    held: &mut Held<Of>,
    viewer: KeyHash,
    offer: FileOffer,
    what: Of,
) {
    held.insert(viewer, Kept { offer, what, at: Instant::now() });
    let all = Arc::downgrade(all);
    tokio::spawn(async move {
        sleep(KEPT).await;
        if let Some(all) = all.upgrade() {
            let old: Vec<_> = all.lock().await.extract_if(|_, kept| kept.at.elapsed() >= KEPT).collect();
            drop(spawn_blocking(move || drop(old)));
        }
    });
}

#[cfg(test)]
mod tests {
    use super::super::walk::Walk;
    use super::*;
    use crate::wire::FilePurpose;

    fn offer(name: &str) -> FileOffer {
        FileOffer { purpose: FilePurpose::Kept, x: 0, y: 0, items: 1, bytes: 0, name: name.to_owned() }
    }

    #[tokio::test]
    async fn forgetting_a_device_drops_only_what_is_kept_for_it() {
        let (keeping, gone, other) = (Keeping::default(), KeyHash([5; 32]), KeyHash([6; 32]));
        for viewer in [gone, other] {
            let what = What::Word(FileMessage::Accept);
            keeping.taken.lock().await.insert(viewer, Kept { offer: offer("a"), what, at: Instant::now() });
            let what = Arc::new(Offered { purpose: FilePurpose::Kept, at: (0, 0), walk: Walk::picture(Vec::new()) });
            keeping.given.lock().await.insert(viewer, Kept { offer: offer("a"), what, at: Instant::now() });
        }
        keeping.forget(&gone.to_hex());
        assert_eq!(keeping.taken.lock().await.keys().collect::<Vec<_>>(), [&other]);
        assert_eq!(keeping.given.lock().await.keys().collect::<Vec<_>>(), [&other]);
        keeping.clear(Duration::ZERO).await;
        assert!(keeping.taken.lock().await.is_empty() && keeping.given.lock().await.is_empty());
    }

    #[tokio::test(start_paused = true)]
    async fn nothing_is_taken_up_past_its_time_nor_for_another_offer() {
        let (mut held, viewer) = (Held::default(), KeyHash([5; 32]));
        let keep = |held: &mut Held<()>| {
            held.insert(viewer, Kept { offer: offer("a"), what: (), at: Instant::now() });
        };
        keep(&mut held);
        assert!(take_up(&mut held, viewer, &offer("b")).is_none());
        assert!(take_up(&mut held, viewer, &offer("a")).is_some() && held.is_empty());
        // The one that removes it may be waiting for the transfer before this.
        keep(&mut held);
        sleep(KEPT).await;
        assert!(take_up(&mut held, viewer, &offer("a")).is_none());
    }
}
