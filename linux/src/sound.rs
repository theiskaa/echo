//! Sound between two computers: what one plays goes to the other as Opus, in datagrams that are never waited for.

mod cut;
mod hearing;
mod jitter;
mod opus;
mod playout;
mod queue;
mod sounding;
mod stream;

use crate::wire::SOUND_RATE;

pub use hearing::{Event, Hearing, Standing};
pub use opus::{Decoder, cookie};
pub use sounding::{Ask, Sounding};
pub use stream::{Stream, Way};

/// In frames.
const MILLISECOND: usize = SOUND_RATE as usize / 1_000;
