//! A stream of sound through PipeWire (`csrc/sound.c`): what this computer plays, or what it is to play.

use std::cell::UnsafeCell;
use std::ffi::{CString, c_char, c_void};
use std::ptr::NonNull;

#[repr(C)]
struct Raw([u8; 0]);

unsafe extern "C" {
    fn echo_sound_open(
        plays: bool,
        channels: u32,
        title: *const c_char,
        samples: extern "C" fn(*mut c_void, *mut f32, u32, u64) -> f64,
        ended: extern "C" fn(*mut c_void),
        owner: *mut c_void,
    ) -> *mut Raw;
    fn echo_sound_close(sound: *mut Raw);
}

pub enum Way {
    /// What goes to this computer's speakers is recorded, whichever they are.
    Records,
    Plays,
}

type Samples = Box<dyn FnMut(&mut [f32], u64) -> f64 + Send>;

struct Owner {
    channels: usize,
    // Each is called on one thread of PipeWire's, which may not be the other's.
    samples: UnsafeCell<Samples>,
    ended: UnsafeCell<Box<dyn FnMut() + Send>>,
}

/// A stream that goes, until it is dropped.
pub struct Stream {
    raw: NonNull<Raw>,
    // Read by PipeWire's threads until the stream is closed.
    _owner: Box<Owner>,
}

// Safe: closing it is all that is done with it, from one thread.
unsafe impl Send for Stream {}

extern "C" fn samples(owner: *mut c_void, samples: *mut f32, frames: u32, at: u64) -> f64 {
    // Safe: the owner outlives the stream, only this call takes this part of it, and the samples are the buffer's own.
    unsafe {
        let owner = &*owner.cast::<Owner>();
        let samples = std::slice::from_raw_parts_mut(samples, frames as usize * owner.channels);
        (*owner.samples.get())(samples, at)
    }
}

extern "C" fn ended(owner: *mut c_void) {
    // Safe: as above.
    unsafe { (*(*owner.cast::<Owner>()).ended.get())() }
}

impl Stream {
    /// Opens a stream of 48 kHz floats, interleaved, by the name a mixer shows for it. None when PipeWire has none.
    ///
    /// `samples` is handed each buffer: what was recorded, with when, in PipeWire's nanoseconds; or one to fill,
    /// answered with how fast it is to play, 1 being as it is. That is asked on PipeWire's own thread, which may be
    /// kept waiting only for a moment. `ended` is called if the stream ends by itself.
    pub fn open(
        way: Way,
        channels: usize,
        title: &str,
        samples_in: impl FnMut(&mut [f32], u64) -> f64 + Send + 'static,
        ended_by_itself: impl FnMut() + Send + 'static,
    ) -> Option<Self> {
        let title = CString::new(title.replace('\0', "")).ok()?;
        let owner = Box::new(Owner {
            channels,
            samples: UnsafeCell::new(Box::new(samples_in)),
            ended: UnsafeCell::new(Box::new(ended_by_itself)),
        });
        // Safe: the title is only read here, and the owner is kept until the stream is closed.
        let raw = unsafe {
            let owner = std::ptr::from_ref(&*owner).cast_mut().cast();
            echo_sound_open(matches!(way, Way::Plays), channels as u32, title.as_ptr(), samples, ended, owner)
        };
        Some(Self { raw: NonNull::new(raw)?, _owner: owner })
    }
}

impl Drop for Stream {
    fn drop(&mut self) {
        // Safe: it is this one's alone, and calls nothing once it is closed.
        unsafe { echo_sound_close(self.raw.as_ptr()) };
    }
}
