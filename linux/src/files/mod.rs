//! Files from another device: taken in, checked and saved. The rules are the shared Mac's, in
//! `Sources/EchoLink/Files` and `Sources/EchoHost/Session/Arrivals.swift`.

mod arrivals;
mod intake;
pub mod offer;
mod pasted;
mod places;
mod receive;
mod store;
mod unpack;

pub use arrivals::{Arrivals, Held, Paste, Pasted};
pub use pasted::{Copy, addresses, tidy};
pub use places::{clear, echo_folder};
pub use receive::Heard;
