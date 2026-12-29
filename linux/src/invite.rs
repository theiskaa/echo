//! The invites this computer holds while it shows a code, and what a viewer sends to prove it read one. The rules
//! are the shared Mac's, in `Sources/EchoLink/Trust/Invites.swift` and `InviteProof.swift`.

use crate::identity::KeyHash;
use crate::wire::{INVITE_SECRET_SIZE, InviteSpent};
use hmac::{Hmac, Mac};
use sha2::Sha256;
use std::time::{Duration, Instant};

/// How long an invite is good from when it first shows: a photo of it is stale within a minute, and one read in
/// its last second on screen still reaches this computer over the tailnet.
pub const LASTING: Duration = Duration::from_secs(60);

fn signed(secret: &[u8; INVITE_SECRET_SIZE], host: KeyHash, viewer: KeyHash) -> Hmac<Sha256> {
    let mut mac = Hmac::<Sha256>::new_from_slice(secret).expect("HMAC takes a key of any length");
    mac.update(b"echo invite v1");
    mac.update(&host.0);
    mac.update(&viewer.0);
    mac
}

/// What a viewer sends in place of an invite's secret: an HMAC keyed with it over both key hashes, as the
/// handshake proved them. A proof carried to another computer, or sent by another device, matches nothing.
pub fn proof(secret: &[u8; INVITE_SECRET_SIZE], host: KeyHash, viewer: KeyHash) -> [u8; 32] {
    signed(secret, host, viewer).finalize().into_bytes().into()
}

// Compared in constant time.
fn matches(proof: &[u8; 32], secret: &[u8; INVITE_SECRET_SIZE], host: KeyHash, viewer: KeyHash) -> bool {
    signed(secret, host, viewer).verify_slice(proof).is_ok()
}

struct Held {
    secret: [u8; INVITE_SECRET_SIZE],
    until: Instant,
    used_by: Option<KeyHash>,
}

/// The invites this computer holds. Each is good for a minute from when it first showed, and for one device: the
/// first to use it. That device may use it again within the minute, as when the person holding it left Echo before
/// the person here had answered. Using one ends the others. The one used is kept until its minute ends, so another
/// device's proof for it is told apart from a proof for none.
#[derive(Default)]
pub struct Invites {
    good: Vec<Held>,
    used: Vec<Held>,
}

impl Invites {
    /// Holds a new invite good from now, beside those shown before it.
    pub fn show(&mut self, secret: [u8; INVITE_SECRET_SIZE], now: Instant) {
        self.good.retain(|held| held.until > now);
        self.used.retain(|held| held.until > now);
        self.good.push(Held { secret, until: now + LASTING, used_by: None });
    }

    fn find(held: &[Held], proof: &[u8; 32], host: KeyHash, viewer: KeyHash, now: Instant) -> Option<usize> {
        held.iter().position(|held| now < held.until && matches(proof, &held.secret, host, viewer))
    }

    /// Whether a proof matches an invite still good for its viewer, changing nothing: none when it does, else whether
    /// its invite was used by another, or ran out or was never shown.
    pub fn check(&self, proof: &[u8; 32], host: KeyHash, viewer: KeyHash, now: Instant) -> Option<InviteSpent> {
        if Self::find(&self.good, proof, host, viewer, now).is_some() {
            return None;
        }
        match Self::find(&self.used, proof, host, viewer, now) {
            Some(held) if self.used[held].used_by == Some(viewer) => None,
            Some(_) => Some(InviteSpent::Used),
            None => Some(InviteSpent::RanOut),
        }
    }

    /// Uses the invite a proof matches: it is good for no other viewer from now, and no other invite is good.
    pub fn spend(&mut self, proof: &[u8; 32], host: KeyHash, viewer: KeyHash, now: Instant) -> Option<InviteSpent> {
        let Some(spent) = Self::find(&self.good, proof, host, viewer, now) else {
            return self.check(proof, host, viewer, now);
        };
        let spent = self.good.swap_remove(spent);
        self.good.clear();
        self.used.push(Held { used_by: Some(viewer), ..spent });
        None
    }

    /// None is good from now. One used is still told apart from one that ran out, until its minute ends.
    pub fn end_good(&mut self) {
        self.good.clear();
    }

    /// Ends every invite, as when the code stops showing: none is good from now, and no secret is held.
    pub fn end(&mut self) {
        self.good.clear();
        self.used.clear();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const HOST: KeyHash = KeyHash([1; 32]);
    const VIEWER: KeyHash = KeyHash([2; 32]);
    const SECRET: [u8; INVITE_SECRET_SIZE] = [7; INVITE_SECRET_SIZE];
    const OTHER: [u8; INVITE_SECRET_SIZE] = [8; INVITE_SECRET_SIZE];

    #[test]
    fn a_proof_is_echos() {
        // The vector in `Tests/EchoLinkTests/Trust/InviteProofTests.swift`.
        let secret: [u8; INVITE_SECRET_SIZE] = std::array::from_fn(|i| 0x20 + i as u8);
        let host = KeyHash(std::array::from_fn(|i| i as u8));
        let viewer = KeyHash(std::array::from_fn(|i| 0x20 + i as u8));
        let hex: String = proof(&secret, host, viewer).iter().map(|byte| format!("{byte:02x}")).collect();
        assert_eq!(hex, "4fe63549d00651b586eb854adfb89c2a26c143868318bf4837b79d09be2a4afd");
    }

    #[test]
    fn a_proof_is_good_for_its_two_keys_only() {
        let mut invites = Invites::default();
        let now = Instant::now();
        invites.show(SECRET, now);
        let other = KeyHash([3; 32]);
        assert_eq!(invites.check(&proof(&SECRET, HOST, other), HOST, VIEWER, now), Some(InviteSpent::RanOut));
        assert_eq!(invites.check(&proof(&SECRET, other, VIEWER), HOST, VIEWER, now), Some(InviteSpent::RanOut));
        assert_eq!(invites.check(&proof(&OTHER, HOST, VIEWER), HOST, VIEWER, now), Some(InviteSpent::RanOut));
        assert_eq!(invites.check(&proof(&SECRET, HOST, VIEWER), HOST, VIEWER, now), None);
    }

    #[test]
    fn an_invite_is_good_for_the_first_device_that_uses_it_and_no_other() {
        let mut invites = Invites::default();
        let now = Instant::now();
        invites.show(SECRET, now);
        let other = KeyHash([3; 32]);
        let (first, second) = (proof(&SECRET, HOST, VIEWER), proof(&SECRET, HOST, other));
        assert_eq!(invites.spend(&first, HOST, VIEWER, now), None);
        assert_eq!(invites.spend(&second, HOST, other, now), Some(InviteSpent::Used));
        assert_eq!(invites.check(&second, HOST, other, now), Some(InviteSpent::Used));
        assert_eq!(invites.spend(&first, HOST, VIEWER, now), None);
    }

    #[test]
    fn using_one_invite_ends_the_others() {
        let mut invites = Invites::default();
        let now = Instant::now();
        invites.show(SECRET, now);
        invites.show(OTHER, now + Duration::from_secs(30));
        let later = now + Duration::from_secs(31);
        assert_eq!(invites.spend(&proof(&OTHER, HOST, VIEWER), HOST, VIEWER, later), None);
        assert_eq!(invites.spend(&proof(&SECRET, HOST, VIEWER), HOST, VIEWER, later), Some(InviteSpent::RanOut));
    }

    #[test]
    fn an_invite_runs_out_after_a_minute() {
        let mut invites = Invites::default();
        let now = Instant::now();
        invites.show(SECRET, now);
        let proof = proof(&SECRET, HOST, VIEWER);
        assert_eq!(invites.check(&proof, HOST, VIEWER, now + LASTING - Duration::from_millis(1)), None);
        assert_eq!(invites.spend(&proof, HOST, VIEWER, now + LASTING), Some(InviteSpent::RanOut));
        // One used is told apart only until its own minute ends.
        invites.show(OTHER, now);
        let other = super::proof(&OTHER, HOST, VIEWER);
        assert_eq!(invites.spend(&other, HOST, VIEWER, now), None);
        assert_eq!(invites.check(&other, HOST, VIEWER, now + LASTING), Some(InviteSpent::RanOut));
    }

    #[test]
    fn the_good_ones_end_and_the_used_one_is_still_known() {
        let mut invites = Invites::default();
        let now = Instant::now();
        invites.show(SECRET, now);
        let used = proof(&SECRET, HOST, VIEWER);
        assert_eq!(invites.spend(&used, HOST, VIEWER, now), None);
        invites.show(OTHER, now);
        invites.end_good();
        assert_eq!(invites.check(&proof(&OTHER, HOST, VIEWER), HOST, VIEWER, now), Some(InviteSpent::RanOut));
        let other = KeyHash([3; 32]);
        assert_eq!(invites.check(&proof(&SECRET, HOST, other), HOST, other, now), Some(InviteSpent::Used));
    }

    #[test]
    fn ending_the_invites_holds_none() {
        let mut invites = Invites::default();
        let now = Instant::now();
        invites.show(SECRET, now);
        invites.show(OTHER, now);
        let other = proof(&OTHER, HOST, VIEWER);
        assert_eq!(invites.spend(&other, HOST, VIEWER, now), None);
        invites.end();
        assert_eq!(invites.check(&other, HOST, VIEWER, now), Some(InviteSpent::RanOut));
        assert_eq!(invites.check(&proof(&SECRET, HOST, VIEWER), HOST, VIEWER, now), Some(InviteSpent::RanOut));
    }
}
