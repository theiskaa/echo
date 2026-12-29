//! Posts a viewer's input on this computer, in order, from a thread of its own: through the compositor's virtual
//! pointer and virtual keyboard. Keys arrive as macOS numbers them, the same key whatever the layout, and go out as
//! Linux numbers them, so this computer's own layout makes the character; text an iPhone's keyboard typed arrives as
//! the characters themselves, and is typed whatever the layout here: a character the layout has is typed with its
//! own key, as a keyboard at this computer types it, and any other on a second keyboard whose layout is made for it.
//! Everything held is let go when the viewer lets go and when the session ends. What the viewer copied is put on the
//! clipboard by this thread too, so a paste, a copy and a let go keep their order. A locked computer takes nothing but
//! its password, from a viewer the person here lets unlock it.

use crate::copies::Copies;
use crate::drags::{Drags, along};
use crate::files::{Landing, Offers, Paste, Pasted, drag_items};
use crate::lock_notify::hyprland_lock_notification_v1::{self, HyprlandLockNotificationV1};
use crate::lock_notify::hyprland_lock_notifier_v1::HyprlandLockNotifierV1;
use crate::screen;
use crate::shortcuts::{self, Shortcuts};
use crate::turn::Turn;
use crate::wire::{ControlMessage, DragItem, InputMessage, KEY_REPEAT_MICROS, Notice, SystemAction, modifiers};
use anyhow::{Context, Result, bail};
use std::collections::{BTreeSet, HashMap};
use std::io::Write;
use std::os::fd::{AsFd, AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::fs::FileExt;
use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender, channel};
use std::time::{Duration, Instant};
use tokio::sync::watch;
use tracing::warn;
use wayland_client::globals::{GlobalListContents, registry_queue_init};
use wayland_client::protocol::{wl_keyboard, wl_output, wl_pointer, wl_registry, wl_seat};
use wayland_client::{Connection, Dispatch, EventQueue, QueueHandle, WEnum, delegate_noop};
use wayland_protocols_misc::zwp_virtual_keyboard_v1::client::{
    zwp_virtual_keyboard_manager_v1, zwp_virtual_keyboard_v1,
};
use wayland_protocols_wlr::virtual_pointer::v1::client::{zwlr_virtual_pointer_manager_v1, zwlr_virtual_pointer_v1};
use xkbcommon::xkb;

// Linux's numbers for the pointer's buttons, in the order macOS counts them: primary, secondary, middle, back, forward.
const BUTTONS: [u32; 5] = [0x110, 0x111, 0x112, 0x113, 0x114];
// One line of a mouse wheel, in the points a Wayland scroll is measured in.
const LINE: f64 = 15.0;
// Each modifier's bit on the wire, its left and right keys as Linux numbers them, and its bit in the keymap's mask.
// A Mac's Command is this computer's Super, and its Option is Alt.
const MODIFIERS: [(u8, u32, u32, u32); 4] = [
    (modifiers::SHIFT, 42, 54, SHIFT_BIT),
    (modifiers::CONTROL, 29, 97, CONTROL_BIT),
    (modifiers::OPTION, 56, 100, 1 << 3),
    (modifiers::COMMAND, 125, 126, SUPER_BIT),
];

// The keys of a US keyboard, in runs of neighbours: the first one's number here, what each types alone, and what
// each types with Shift.
const US_KEYS: [(u32, &str, &str); 7] = [
    (41, "`", "~"),
    (2, "1234567890-=", "!@#$%^&*()_+"),
    (16, "qwertyuiop[]", "QWERTYUIOP{}"),
    (30, "asdfghjkl;'", "ASDFGHJKL:\""),
    (43, "\\", "|"),
    (44, "zxcvbnm,./", "ZXCVBNM<>?"),
    (57, " ", " "),
];
// The keys that type a character on every layout, as Linux numbers them: the row of numbers, the three rows of
// letters with their punctuation, and the one more an ISO keyboard has.
const CHARACTER_KEYS: [u32; 48] = [
    41, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 30, 31, 32, 33, 34,
    35, 36, 37, 38, 39, 40, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 86,
];
const SPACE: u32 = 57;
// The most characters the typing layout holds, each of its groups filling the character keys once; a text that
// needs more starts it over.
const LAYOUT_ROOM: usize = CHARACTER_KEYS.len() * 4;
// How often this computer is told that somebody is here, while a device is. Not measured: Omarchy locks itself after
// two and a half minutes with nobody at it, and a person may make that shorter.
const AWAKE: Duration = Duration::from_secs(30);
// How long a key of the typing layout is held, and rested after, so the change of layout it comes with has reached
// the program typed into before the next.
const KEY_REST: Duration = Duration::from_millis(2);
// Bits in the keymap's mask.
pub const SHIFT_BIT: u32 = 1 << 0;
const CAPS_BIT: u32 = 1 << 1;
const CONTROL_BIT: u32 = 1 << 2;
const NUM_BIT: u32 = 1 << 4;
pub const SUPER_BIT: u32 = 1 << 6;
// What AltGr holds, on the layouts that have it.
const LEVEL3_BIT: u32 = 1 << 7;
// How long the clipboard is given to take what was written before the key that pastes it goes.
const COPY_SETTLES: Duration = Duration::from_millis(30);
const CAPS_LOCK: u32 = 58;
// Where a US keyboard has it.
const V: u32 = 47;
const SUPER: u32 = 125;
const ALT: u32 = 56;
const SHIFT: u32 = 42;
const ESCAPE: u32 = 1;
const RETURN: u32 = 28;

fn is_modifier(key: u32) -> bool {
    MODIFIERS.iter().any(|(_, left, right, _)| key == *left || key == *right)
}

/// The key that types `character` on a US keyboard, as Linux numbers it, and whether Shift is held for it.
fn us_key(character: char) -> Option<(u32, bool)> {
    for (first, alone, shifted) in US_KEYS {
        for (typed, shift) in [(alone, false), (shifted, true)] {
            if let Some(at) = typed.chars().position(|known| known == character) {
                return Some((first + at as u32, shift));
            }
        }
    }
    None
}

/// The letter a key types here, by its place on a US keyboard where the layout has no Latin letters.
fn letter(strokes: &HashMap<char, Stroke>, key: u32) -> Option<char> {
    let mut letters = 'a'..='z';
    if letters.clone().any(|letter| strokes.contains_key(&letter)) {
        letters.find(|letter| strokes.get(letter).is_some_and(|stroke| stroke.key == key && stroke.held == 0))
    } else {
        letters.find(|letter| us_key(*letter) == Some((key, false)))
    }
}

/// Where a character is on a layout: its key as Linux numbers it, the layout's group, and the modifiers held, as the
/// keymap's mask has them.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct Stroke {
    key: u32,
    group: u32,
    held: u32,
}

/// The characters the layout in `text` types with a character key alone, with Shift, with AltGr or with both, and where
/// each is. One that several places type is typed at the first: the earliest group, and there with the least held.
fn strokes(text: &str) -> HashMap<char, Stroke> {
    let mut known = HashMap::new();
    let context = xkb::Context::new(xkb::CONTEXT_NO_FLAGS);
    let Some(keymap) =
        xkb::Keymap::new_from_string(&context, text.to_owned(), xkb::KEYMAP_FORMAT_TEXT_V1, xkb::KEYMAP_COMPILE_NO_FLAGS)
    else {
        return known;
    };
    // What a key types is asked of the layout as a program typed into asks it: with the modifiers and the group
    // it is told, and nothing locked.
    let mut state = xkb::State::new(&keymap);
    for group in 0..keymap.num_layouts() {
        for held in [0, SHIFT_BIT, LEVEL3_BIT, SHIFT_BIT | LEVEL3_BIT] {
            state.update_mask(held, 0, 0, 0, 0, group);
            for key in CHARACTER_KEYS.into_iter().chain([SPACE]) {
                let typed = char::from_u32(state.key_get_utf32(xkb::Keycode::new(key + 8)));
                if let Some(character) = typed.filter(|character| !character.is_control()) {
                    known.entry(character).or_insert(Stroke { key, group, held });
                }
            }
        }
    }
    known
}

/// The letters beside `character` in Unicode, which a text in its script is likely to need next. Given a place in
/// the typing layout along with it, they save handing the compositor a new layout for each. Only the scripts with
/// an alphabet are worth it.
fn kin(character: char) -> Vec<char> {
    if !character.is_alphabetic() || character as u32 >= 0x2000 {
        return Vec::new();
    }
    let first = character as u32 & !0x3f;
    (first..first + 0x40).filter_map(char::from_u32).filter(|near| near.is_alphabetic() && *near != character).collect()
}

/// A layout that types `characters`: the first of them on the character keys in order, the next on the same keys in
/// the layout's second group, and so on. A character has a character key, not the first keys there are as `wtype`
/// gives it, because a program that goes by where a key is, as a terminal does for the programs that ask it to,
/// would take those for Escape, Tab and Return.
fn layout(characters: &[char]) -> String {
    let mut text = String::from("xkb_keymap {\nxkb_keycodes \"(unnamed)\" {\nminimum = 8;\nmaximum = 255;\n");
    for key in CHARACTER_KEYS {
        text += &format!("<K{key}> = {};\n", key + 8);
    }
    text += "};\nxkb_types \"(unnamed)\" { include \"complete\" };\n";
    text += "xkb_compatibility \"(unnamed)\" { include \"complete\" };\nxkb_symbols \"(unnamed)\" {\n";
    for (at, key) in CHARACTER_KEYS.into_iter().enumerate() {
        let groups: Vec<String> = characters
            .iter()
            .skip(at)
            .step_by(CHARACTER_KEYS.len())
            .enumerate()
            .map(|(group, character)| format!("symbols[Group{}] = [U{:04X}]", group + 1, *character as u32))
            .collect();
        if !groups.is_empty() {
            text += &format!("key <K{key}> {{ {} }};\n", groups.join(", "));
        }
    }
    text += "};\n};\n";
    text
}

/// The key Linux numbers for the key macOS numbers `code`, by where the key is on the keyboard.
fn linux_key(code: u16) -> Option<u32> {
    let key = match code {
        0x00 => 30,  // A
        0x01 => 31,  // S
        0x02 => 32,  // D
        0x03 => 33,  // F
        0x04 => 35,  // H
        0x05 => 34,  // G
        0x06 => 44,  // Z
        0x07 => 45,  // X
        0x08 => 46,  // C
        0x09 => 47,  // V
        0x0A => 86,  // the key beside the left Shift on ISO keyboards
        0x0B => 48,  // B
        0x0C => 16,  // Q
        0x0D => 17,  // W
        0x0E => 18,  // E
        0x0F => 19,  // R
        0x10 => 21,  // Y
        0x11 => 20,  // T
        0x12 => 2,   // 1
        0x13 => 3,   // 2
        0x14 => 4,   // 3
        0x15 => 5,   // 4
        0x16 => 7,   // 6
        0x17 => 6,   // 5
        0x18 => 13,  // =
        0x19 => 10,  // 9
        0x1A => 8,   // 7
        0x1B => 12,  // -
        0x1C => 9,   // 8
        0x1D => 11,  // 0
        0x1E => 27,  // ]
        0x1F => 24,  // O
        0x20 => 22,  // U
        0x21 => 26,  // [
        0x22 => 23,  // I
        0x23 => 25,  // P
        0x24 => 28,  // Return
        0x25 => 38,  // L
        0x26 => 36,  // J
        0x27 => 40,  // '
        0x28 => 37,  // K
        0x29 => 39,  // ;
        0x2A => 43,  // backslash
        0x2B => 51,  // ,
        0x2C => 53,  // /
        0x2D => 49,  // N
        0x2E => 50,  // M
        0x2F => 52,  // .
        0x30 => 15,  // Tab
        0x31 => 57,  // Space
        0x32 => 41,  // `
        0x33 => 14,  // Delete, which Linux calls Backspace
        0x35 => 1,   // Escape
        0x36 => 126, // right Command
        0x37 => 125, // Command
        0x38 => 42,  // Shift
        0x39 => 58,  // Caps Lock
        0x3A => 56,  // Option
        0x3B => 29,  // Control
        0x3C => 54,  // right Shift
        0x3D => 100, // right Option
        0x3E => 97,  // right Control
        0x40 => 187, // F17
        0x41 => 83,  // keypad .
        0x43 => 55,  // keypad *
        0x45 => 78,  // keypad +
        0x47 => 69,  // keypad Clear, where Num Lock is
        0x48 => 115, // volume up
        0x49 => 114, // volume down
        0x4A => 113, // mute
        0x4B => 98,  // keypad /
        0x4C => 96,  // keypad Enter
        0x4E => 74,  // keypad -
        0x4F => 188, // F18
        0x50 => 189, // F19
        0x51 => 117, // keypad =
        0x52 => 82,  // keypad 0
        0x53 => 79,  // keypad 1
        0x54 => 80,  // keypad 2
        0x55 => 81,  // keypad 3
        0x56 => 75,  // keypad 4
        0x57 => 76,  // keypad 5
        0x58 => 77,  // keypad 6
        0x59 => 71,  // keypad 7
        0x5A => 190, // F20
        0x5B => 72,  // keypad 8
        0x5C => 73,  // keypad 9
        0x60 => 63,  // F5
        0x61 => 64,  // F6
        0x62 => 65,  // F7
        0x63 => 61,  // F3
        0x64 => 66,  // F8
        0x65 => 67,  // F9
        0x67 => 87,  // F11
        0x69 => 183, // F13
        0x6A => 186, // F16
        0x6B => 184, // F14
        0x6D => 68,  // F10
        0x6F => 88,  // F12
        0x71 => 185, // F15
        0x72 => 110, // Help, where Insert is
        0x73 => 102, // Home
        0x74 => 104, // Page Up
        0x75 => 111, // forward Delete
        0x76 => 62,  // F4
        0x77 => 107, // End
        0x78 => 60,  // F2
        0x79 => 109, // Page Down
        0x7A => 59,  // F1
        0x7B => 105, // left arrow
        0x7C => 106, // right arrow
        0x7D => 108, // down arrow
        0x7E => 103, // up arrow
        _ => return None,
    };
    Some(key)
}

enum Order {
    Post(InputMessage),
    Show(u32, u32),
    TellPace,
    Paste(Paste),
    Land(Landing),
    // Files the viewer drags out of the picture, what they are offered as, and which press holds them.
    CarriedOut(Vec<PathBuf>, Vec<DragItem>, u64),
    ReleaseKeys,
    Release,
    Stop,
}

/// What a viewer's input is posted under.
pub struct Terms {
    pub say: tokio::sync::mpsc::UnboundedSender<ControlMessage>,
    /// Whether the viewer is an iPhone or iPad. It has no moment it lets go of this computer as a Mac's window does, so
    /// it is sent what is copied here as it is made, and its keys are pressed and let go at once.
    pub handheld: bool,
    /// The session's, held until the thread ends.
    pub turn: Arc<Turn>,
    /// Whether this computer is locked: then nothing is posted but its password, from a viewer that may unlock it.
    pub locked: Arc<AtomicBool>,
    pub may_unlock: watch::Receiver<bool>,
    pub offers: Arc<Offers>,
}

/// The injector's thread, and the way to hand it input. Dropping it lets go of everything held and stops the thread.
pub struct Injector {
    orders: Sender<Order>,
    acts: Arc<AtomicU64>,
    place: AtomicU32,
}

impl Injector {
    /// Starts the injector's thread; a viewer whose input can't be posted here is told it can only watch.
    pub fn start(terms: Terms) -> Result<Self> {
        let (orders, ordered) = channel();
        let own = orders.clone();
        std::thread::Builder::new()
            .name("echo-input".into())
            .spawn(move || {
                terms.turn.wait();
                let say = terms.say.clone();
                if let Err(error) = run(own, ordered, terms) {
                    warn!("Input can't be posted here: {error:#}");
                    let _ = say.send(ControlMessage::Notice(Notice::WatchOnly));
                }
            })
            .context("starting the input thread")?;
        Ok(Self { orders, acts: Arc::default(), place: AtomicU32::new(0) })
    }

    /// How many times the viewer pressed anything, or was shown another display: what is under a point of the picture
    /// may be another thing after each.
    pub fn acts(&self) -> Arc<AtomicU64> {
        self.acts.clone()
    }

    /// Posts one message, after those before it.
    pub fn post(&self, message: InputMessage) {
        if !matches!(
            message,
            InputMessage::Pointer { .. }
                | InputMessage::Key { down: false, .. }
                | InputMessage::Click { down: false, .. }
                | InputMessage::Clipboard(_)
                | InputMessage::FrameAck { .. }
        ) {
            self.acts.fetch_add(1, Ordering::Relaxed);
        }
        let _ = self.orders.send(Order::Post(message));
    }

    /// The viewer shows this display: the pointer's positions are places on it, and count only when they name
    /// this `place`, so one sent for a display shown before lands nowhere.
    pub fn show(&self, display: u32, place: u32) {
        if self.place.swap(place, Ordering::Relaxed) != place {
            self.acts.fetch_add(1, Ordering::Relaxed);
        }
        let _ = self.orders.send(Order::Show(display, place));
    }

    /// What the viewer copied becomes what is copied here.
    pub fn copy(&self, text: String) {
        self.post(InputMessage::Clipboard(text));
    }

    /// Files or a picture the viewer pasted go on the clipboard and are pasted, after the input before them.
    pub fn paste(&self, paste: Paste) {
        let _ = self.orders.send(Order::Paste(paste));
    }

    /// Files the viewer dropped are let go where it did, after the input before them.
    pub fn land(&self, landing: Landing) {
        let _ = self.orders.send(Order::Land(landing));
    }

    /// Tells the viewer how it is to repeat a key held there.
    pub fn tell_pace(&self) {
        let _ = self.orders.send(Order::TellPace);
    }

    /// Lets go of the keys held but the modifiers, for a viewer that has gone quiet and can't.
    pub fn release_keys(&self) {
        let _ = self.orders.send(Order::ReleaseKeys);
    }

    /// Lets go of everything held, for one that stays quiet.
    pub fn release(&self) {
        let _ = self.orders.send(Order::Release);
    }

    /// Lets go of everything held and stops the thread, after what was handed to it before.
    pub fn stop(&self) {
        let _ = self.orders.send(Order::Stop);
    }
}

impl Drop for Injector {
    fn drop(&mut self) {
        self.stop();
    }
}

/// (scratch) Types `text` here as an iPhone's keyboard sends it: a message for each character, with Return and
/// Delete as keys, a tap of Delete held for a second, `gap` apart; or all of it in one message when `whole`. A seat
/// with no keyboard, as a test compositor's is, is first given one with the `layouts` named, so the text is typed as on
/// a computer with them.
pub fn type_as_iphone(text: &str, gap: Duration, layouts: Option<&str>, whole: bool) -> Result<()> {
    let _keyboard = layouts.map(seat_keyboard).transpose()?;
    let (say, _said) = tokio::sync::mpsc::unbounded_channel();
    let injector = Injector::start(Terms {
        say,
        handheld: true,
        turn: Turn::after(&Arc::default(), 1),
        locked: Arc::default(),
        may_unlock: watch::channel(false).1,
        offers: Arc::default(),
    })?;
    let tap = |code: u16, held: Duration| {
        injector.post(InputMessage::Key { code, down: true, modifiers: 0, sent: 0 });
        std::thread::sleep(held);
        injector.post(InputMessage::Key { code, down: false, modifiers: 0, sent: 0 });
    };
    if whole {
        injector.post(InputMessage::TypedText { text: text.to_owned(), sent: 0 });
    } else {
        for character in text.chars() {
            match character {
                '\n' => tap(0x24, Duration::ZERO),
                '\t' => tap(0x30, Duration::ZERO),
                '\u{8}' => tap(0x33, Duration::from_secs(1)),
                other => injector.post(InputMessage::TypedText { text: other.to_string(), sent: 0 }),
            }
            std::thread::sleep(gap);
        }
    }
    // The thread is given the time to post what it was handed before it is stopped.
    std::thread::sleep(Duration::from_millis(400) + gap);
    Ok(())
}

/// (scratch) A keyboard for the seat with the `layouts` named, as `us,ge`, held for as long as what is returned.
fn seat_keyboard(layouts: &str) -> Result<(Connection, zwp_virtual_keyboard_v1::ZwpVirtualKeyboardV1)> {
    let context = xkb::Context::new(xkb::CONTEXT_NO_FLAGS);
    let keymap = xkb::Keymap::new_from_names(&context, "evdev", "pc105", layouts, "", None, xkb::KEYMAP_COMPILE_NO_FLAGS)
        .with_context(|| format!("no layout named {layouts}"))?;
    let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
    let (globals, mut queue) = registry_queue_init::<Seat>(&connection).context("reading the compositor's globals")?;
    let handle = queue.handle();
    let seat: wl_seat::WlSeat = globals.bind(&handle, 1..=7, ()).context("the compositor has no seat")?;
    let keyboards: zwp_virtual_keyboard_manager_v1::ZwpVirtualKeyboardManagerV1 =
        globals.bind(&handle, 1..=1, ()).context("the compositor takes no virtual keyboard")?;
    let keyboard = keyboards.create_virtual_keyboard(&seat, &handle, ());
    let (file, size) = layout_file(&keymap.get_as_string(xkb::KEYMAP_FORMAT_TEXT_V1))?;
    keyboard.keymap(wl_keyboard::KeymapFormat::XkbV1 as u32, file.as_fd(), size);
    // A key of it makes it the keyboard the seat hands its layout out from.
    for state in [1, 0] {
        keyboard.key(0, SHIFT, state);
    }
    let mut state = Seat::default();
    queue.roundtrip(&mut state).context("giving the seat a keyboard")?;
    Ok((connection, keyboard))
}

// The layout a seat with no keyboard of its own is given: the US one, from the layouts the compositor has.
const US_LAYOUT: &str = "xkb_keymap {\nxkb_keycodes { include \"evdev+aliases(qwerty)\" };\nxkb_types { include \"complete\" };\nxkb_compat { include \"complete\" };\nxkb_symbols { include \"pc+us+inet(evdev)\" };\n};\n";

#[derive(Default)]
struct Seat {
    // Whether the seat has a keyboard: asking for the keyboard of one that has none ends the connection.
    has_keyboard: bool,
    // The layout this computer's keyboards use, as the compositor hands it out.
    keymap: Option<(OwnedFd, u32)>,
    // How many times a second a key held here repeats, and the milliseconds before it begins to.
    repeats: Option<(i32, i32)>,
    is_locked: bool,
}

impl Dispatch<wl_seat::WlSeat, ()> for Seat {
    fn event(
        seat: &mut Self,
        _: &wl_seat::WlSeat,
        event: wl_seat::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let wl_seat::Event::Capabilities { capabilities: WEnum::Value(capabilities) } = event {
            seat.has_keyboard = capabilities.contains(wl_seat::Capability::Keyboard);
        }
    }
}

/// A layout's text in a file in memory, as a compositor is handed one: the text, then a zero byte.
fn layout_file(text: &str) -> Result<(std::fs::File, u32)> {
    let raw = unsafe { libc::memfd_create(c"echo-layout".as_ptr(), libc::MFD_CLOEXEC) };
    if raw < 0 {
        bail!("no memory file for the layout");
    }
    let mut file = std::fs::File::from(unsafe { OwnedFd::from_raw_fd(raw) });
    file.write_all(text.as_bytes()).context("writing the layout")?;
    file.write_all(&[0]).context("writing the layout")?;
    Ok((file, text.len() as u32 + 1))
}

/// The text of a layout the compositor handed out in a file.
fn layout_text(file: OwnedFd, size: u32) -> Result<String> {
    let mut bytes = vec![0; size as usize];
    std::fs::File::from(file).read_exact_at(&mut bytes, 0).context("reading the compositor's layout")?;
    let end = bytes.iter().position(|byte| *byte == 0).unwrap_or(bytes.len());
    Ok(String::from_utf8_lossy(&bytes[..end]).into_owned())
}

impl Dispatch<wl_keyboard::WlKeyboard, ()> for Seat {
    fn event(
        seat: &mut Self,
        _: &wl_keyboard::WlKeyboard,
        event: wl_keyboard::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            wl_keyboard::Event::Keymap { format: WEnum::Value(wl_keyboard::KeymapFormat::XkbV1), fd, size } => {
                seat.keymap = Some((fd, size));
            }
            wl_keyboard::Event::RepeatInfo { rate, delay } => seat.repeats = Some((rate, delay)),
            _ => {}
        }
    }
}

impl Dispatch<HyprlandLockNotificationV1, ()> for Seat {
    fn event(
        seat: &mut Self,
        _: &HyprlandLockNotificationV1,
        event: hyprland_lock_notification_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        seat.is_locked = matches!(event, hyprland_lock_notification_v1::Event::Locked);
    }
}

impl Dispatch<wl_registry::WlRegistry, GlobalListContents> for Seat {
    fn event(
        _: &mut Self,
        _: &wl_registry::WlRegistry,
        _: wl_registry::Event,
        _: &GlobalListContents,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
    }
}

delegate_noop!(Seat: ignore wl_output::WlOutput);
delegate_noop!(Seat: ignore HyprlandLockNotifierV1);
delegate_noop!(Seat: ignore zwlr_virtual_pointer_manager_v1::ZwlrVirtualPointerManagerV1);
delegate_noop!(Seat: ignore zwlr_virtual_pointer_v1::ZwlrVirtualPointerV1);
delegate_noop!(Seat: ignore zwp_virtual_keyboard_manager_v1::ZwpVirtualKeyboardManagerV1);
delegate_noop!(Seat: ignore zwp_virtual_keyboard_v1::ZwpVirtualKeyboardV1);

/// Types the characters this computer's layout has no key for, much as `wtype` does: on a keyboard of its own whose
/// layout is made of the characters typed.
struct Typist {
    connection: Connection,
    keyboard: zwp_virtual_keyboard_v1::ZwpVirtualKeyboardV1,
    // The characters the layout has: each is typed by the character key its place here counts to, in the group
    // the count has gone round to.
    characters: Vec<char>,
    // The group the compositor was last told the keyboard is in.
    group: u32,
    turn: Arc<Turn>,
    locked: Arc<AtomicBool>,
}

impl Typist {
    fn upload(&mut self) -> Result<()> {
        let (file, size) = layout_file(&layout(&self.characters))?;
        self.keyboard.keymap(wl_keyboard::KeymapFormat::XkbV1 as u32, file.as_fd(), size);
        self.keyboard.modifiers(0, 0, 0, self.group);
        self.connection.roundtrip().context("handing the compositor the typing layout")?;
        Ok(())
    }

    fn tap(&mut self, place: usize, time: u32) -> Result<()> {
        let group = (place / CHARACTER_KEYS.len()) as u32;
        if group != self.group {
            self.group = group;
            self.keyboard.modifiers(0, 0, 0, group);
        }
        for state in [1, 0] {
            self.keyboard.key(time, CHARACTER_KEYS[place % CHARACTER_KEYS.len()], state);
            self.connection.roundtrip().context("typing")?;
            std::thread::sleep(KEY_REST);
        }
        Ok(())
    }

    // A character new to the layout takes the next place in it, and the letters around it the places after while
    // there are places to spare.
    fn add(&mut self, character: char) {
        self.characters.push(character);
        for near in kin(character) {
            if self.characters.len() >= LAYOUT_ROOM {
                break;
            }
            if !self.characters.contains(&near) {
                self.characters.push(near);
            }
        }
    }

    fn type_text(&mut self, text: &str, started: Instant) -> Result<()> {
        let characters: Vec<char> = text.chars().collect();
        let mut at = 0;
        while at < characters.len() {
            // As many of the characters as the layout has room for go in one run, its new ones added first.
            let (mut end, mut grew) = (at, false);
            while end < characters.len() {
                if !self.characters.contains(&characters[end]) {
                    if self.characters.len() >= LAYOUT_ROOM {
                        if end > at {
                            break;
                        }
                        self.characters.clear();
                    }
                    self.add(characters[end]);
                    grew = true;
                }
                end += 1;
            }
            if grew {
                self.upload()?;
            }
            for character in &characters[at..end] {
                // A long text takes seconds.
                if self.turn.is_stopped() || self.locked.load(Ordering::Relaxed) {
                    return Ok(());
                }
                if let Some(place) = self.characters.iter().position(|known| known == character) {
                    self.tap(place, started.elapsed().as_millis() as u32)?;
                }
            }
            at = end;
        }
        Ok(())
    }
}

/// How a key held here repeats, as a viewer is told it: the microseconds before it begins to and between two, or none
/// where it doesn't. `rate` is the times a second, and `delay` in milliseconds, as the compositor tells them.
fn pace(rate: i32, delay: i32) -> ControlMessage {
    let (least, most) = KEY_REPEAT_MICROS.into_inner();
    let told = |micros: i64| micros.clamp(least.into(), most.into()) as u32;
    let (delay_us, interval_us) = match rate {
        1.. => (told(i64::from(delay) * 1000), told(1_000_000 / i64::from(rate))),
        _ => (0, 0),
    };
    ControlMessage::KeyRepeatPace { delay_us, interval_us }
}

/// What is held on this computer for the viewer, and the devices it is held on.
struct Held {
    keyboard: zwp_virtual_keyboard_v1::ZwpVirtualKeyboardV1,
    pointer: zwlr_virtual_pointer_v1::ZwlrVirtualPointerV1,
    // On no display, for `stay_awake`: one on the display shown would be drawn to it from another on sway.
    presence: zwlr_virtual_pointer_v1::ZwlrVirtualPointerV1,
    keys: BTreeSet<u32>,
    buttons: BTreeSet<u32>,
    // Whether Caps Lock is on at the viewer.
    is_caps: bool,
    // The key held for which Control stands in for Super.
    as_control: Option<u32>,
    // The shortcuts this computer has; none where they can't be read, and then Super stays Super.
    shortcuts: Option<Shortcuts>,
    started: Instant,
    // The display shown, and the place it has: the pointer's messages count only when they name it.
    display: u32,
    place: u32,
    // What a drag that left the picture holds is being looked at.
    looks: Option<std::thread::JoinHandle<()>>,
    // The viewer took over the drag under its press.
    is_carried_out: bool,
    // How many times a button went down.
    presses: u64,
    orders: Sender<Order>,
    // Where each character this computer's layout has is on it.
    strokes: HashMap<char, Stroke>,
    // Made with the first character typed that the layout has no key for.
    typist: Option<Typist>,
    makes: (zwp_virtual_keyboard_manager_v1::ZwpVirtualKeyboardManagerV1, wl_seat::WlSeat, QueueHandle<Seat>),
    connection: Connection,
    copies: Copies,
    terms: Terms,
}

impl Held {
    fn time(&self) -> u32 {
        self.started.elapsed().as_millis() as u32
    }

    // The modifiers held, as the keymap's mask has them.
    fn mask(&self) -> u32 {
        let held = MODIFIERS
            .iter()
            .filter(|(_, left, right, _)| self.keys.contains(left) || self.keys.contains(right))
            .fold(0, |mask, (_, _, _, bit)| mask | bit);
        if self.as_control.is_some() { held & !SUPER_BIT | CONTROL_BIT } else { held }
    }

    // The locks that are on. Num Lock always is, as a Mac's keypad only types digits.
    fn locks(&self) -> u32 {
        if self.is_caps { NUM_BIT | CAPS_BIT } else { NUM_BIT }
    }

    // The compositor takes a virtual keyboard's modifiers from what it is told, not from its keys.
    fn tell(&self) {
        self.keyboard.modifiers(self.mask(), 0, self.locks(), 0);
    }

    // Whether Control stands in for Super with this key: a letter no shortcut here takes, and not into a terminal.
    fn goes_as_control(&self, key: u32) -> bool {
        let (Some(shortcuts), Some(letter)) = (&self.shortcuts, letter(&self.strokes, key)) else {
            return false;
        };
        shortcuts.leaves(self.mask(), letter, key) && !shortcuts::in_terminal()
    }

    fn press(&mut self, key: u32) {
        if !self.keys.contains(&key) {
            self.as_control = None;
            self.as_control = self.goes_as_control(key).then_some(key);
            // Told with each press, changed or not: Hyprland tells the program in front of other modifiers meanwhile,
            // as one of its own shortcuts or the typing keyboard does.
            self.tell();
        }
        self.key(key, true);
    }

    fn release(&mut self, key: u32) {
        self.key(key, false);
        if self.as_control == Some(key) {
            self.as_control = None;
            self.tell();
        }
    }

    fn key(&mut self, key: u32, down: bool) {
        let changed = if down { self.keys.insert(key) } else { self.keys.remove(&key) };
        if !changed {
            return;
        }
        self.keyboard.key(self.time(), key, u32::from(down));
        if is_modifier(key) {
            self.tell();
        }
    }

    // A key goes with exactly the modifiers that were sent: one sent and not held is pressed for it, and one held
    // and not sent is let go.
    fn typed(&mut self, code: u16, down: bool, sent: u8) {
        let Some(key) = linux_key(code) else {
            return;
        };
        self.is_caps = sent & modifiers::CAPS_LOCK != 0;
        // Its own key isn't pressed, as it may be another here: Omarchy's begins an accent.
        if key == CAPS_LOCK {
            return self.tell();
        }
        if is_modifier(key) {
            return self.key(key, down);
        }
        // How the viewer ends a drag it took over. No drag here ends with it, and the program in front would take it.
        if key == ESCAPE && self.is_carried_out {
            return self.end_drag();
        }
        for (bit, left, right, _) in MODIFIERS {
            let held = self.keys.contains(&left) || self.keys.contains(&right);
            if sent & bit != 0 && !held && down {
                self.key(left, true);
            } else if sent & bit == 0 && held {
                self.key(left, false);
                self.key(right, false);
            }
        }
        if down {
            self.press(key);
        }
        // An iPhone can't tell when its keyboard's Delete is let go, so one tap holds it for a second. Held here as
        // long, it would repeat, so each press is over at once, and the viewer sends the next ones of a key held there
        // itself.
        if !down || self.terms.handheld {
            self.release(key);
        }
    }

    fn moved(&mut self, x: u16, y: u16) {
        self.pointer.motion_absolute(self.time(), along(x), along(y), 65_535, 65_535);
        self.pointer.frame();
    }

    fn button(&mut self, number: u8, down: bool) {
        let Some(&button) = BUTTONS.get(usize::from(number)) else {
            return;
        };
        let changed = if down { self.buttons.insert(button) } else { self.buttons.remove(&button) };
        if changed {
            self.is_carried_out &= button != BUTTONS[0];
            self.presses += u64::from(down);
            let state = if down { wl_pointer::ButtonState::Pressed } else { wl_pointer::ButtonState::Released };
            self.pointer.button(self.time(), button, state);
            self.pointer.frame();
        }
    }

    // The wire's deltas say which way the content moves, in hundredths; Wayland's say which way the view moves.
    fn scrolled(&mut self, dx: i32, dy: i32, lines: bool) {
        let unit = if lines { LINE } else { 1.0 };
        let source = if lines { wl_pointer::AxisSource::Wheel } else { wl_pointer::AxisSource::Finger };
        self.pointer.axis_source(source);
        for (delta, axis) in [(dy, wl_pointer::Axis::VerticalScroll), (dx, wl_pointer::Axis::HorizontalScroll)] {
            if delta == 0 {
                continue;
            }
            let amount = -f64::from(delta) / 100.0;
            if lines {
                // A wheel's clicks, for the programs that count them; at least one for any turn.
                let clicks = amount.round() as i32;
                let clicks = if clicks == 0 { amount.signum() as i32 } else { clicks };
                self.pointer.axis_discrete(self.time(), axis, amount * unit, clicks);
            } else {
                self.pointer.axis(self.time(), axis, amount * unit);
            }
        }
        self.pointer.frame();
    }

    fn let_go(&mut self) {
        // Not told where nothing was held: it counts as input here, and would light a locked computer's display.
        if !self.keys.is_empty() || self.is_caps || self.as_control.is_some() {
            for key in self.keys.clone() {
                self.release(key);
            }
            self.is_caps = false;
            self.as_control = None;
            self.tell();
        }
        for button in self.buttons.clone() {
            let number = BUTTONS.iter().position(|known| *known == button).unwrap_or(0);
            self.button(number as u8, false);
        }
    }

    // A key held repeats here; a modifier or a button doesn't.
    fn let_keys_go(&mut self) {
        for key in self.keys.clone().into_iter().filter(|key| !is_modifier(*key)) {
            self.release(key);
        }
    }

    // A key pressed and let go with these modifiers held, those not held already pressed for it alone.
    fn chord(&mut self, with: &[u32], key: u32) {
        let pressed: Vec<u32> = with.iter().copied().filter(|modifier| !self.keys.contains(modifier)).collect();
        for modifier in &pressed {
            self.key(*modifier, true);
        }
        self.press(key);
        self.release(key);
        for modifier in pressed.iter().rev() {
            self.key(*modifier, false);
        }
    }

    fn holds_modifier(&self) -> bool {
        MODIFIERS.iter().any(|(_, left, right, _)| self.keys.contains(left) || self.keys.contains(right))
    }

    // Text an iPhone's keyboard typed. One character while a modifier is held is a shortcut: the key that types it
    // goes on this computer's keyboard, with what is held. Anything else is typed as it is, whatever the layout:
    // a character the layout has by its own key, with Shift or AltGr when it takes them and nothing else held, and
    // the others on the typing keyboard.
    fn text(&mut self, text: &str) {
        let mut characters = text.chars();
        if let (Some(only), None, true) = (characters.next(), characters.next(), self.holds_modifier()) {
            // One that takes AltGr here goes by its place on a US keyboard, as one the layout hasn't.
            let here = self.strokes.get(&only).filter(|stroke| stroke.held & !SHIFT_BIT == 0);
            if let Some((key, shift)) = here.map(|stroke| (stroke.key, stroke.held != 0)).or_else(|| us_key(only)) {
                return self.chord(if shift { &[SHIFT] } else { &[] }, key);
            }
        }
        // The modifiers held and locked and the group the compositor was last told, and whether Shift's key is down
        // for the text.
        let held = (self.mask(), self.locks(), 0);
        let (mut told, mut shifted) = (held, false);
        // Shift's own key goes down and up around what takes it, as at a keyboard, unless the viewer holds it.
        let presses_shift = !self.keys.contains(&SHIFT) && !self.keys.contains(&MODIFIERS[0].2);
        let mut others = String::new();
        for character in text.chars().filter(|character| !character.is_control()) {
            let Some(stroke) = self.strokes.get(&character).copied() else {
                others.push(character);
                continue;
            };
            if !others.is_empty() {
                self.settle(&mut told, &mut shifted, held);
                self.type_others(&std::mem::take(&mut others));
                // It takes seconds for a long text, and stops where either happens.
                if self.terms.turn.is_stopped() || self.is_locked() {
                    break;
                }
            }
            let time = self.time();
            if presses_shift && (stroke.held & SHIFT_BIT != 0) != shifted {
                shifted = !shifted;
                self.keyboard.key(time, SHIFT, u32::from(shifted));
            }
            let wanted = (stroke.held, 0, stroke.group);
            if wanted != told {
                told = wanted;
                self.keyboard.modifiers(wanted.0, 0, wanted.1, wanted.2);
            }
            // A key the viewer holds is let go first, so this is a press of its own.
            if self.keys.remove(&stroke.key) {
                self.keyboard.key(time, stroke.key, 0);
            }
            self.keyboard.key(time, stroke.key, 1);
            self.keyboard.key(time, stroke.key, 0);
        }
        self.settle(&mut told, &mut shifted, held);
        if !others.is_empty() {
            self.type_others(&others);
        }
    }

    // Puts the keyboard back as the viewer holds it, after text typed on it.
    fn settle(&mut self, told: &mut (u32, u32, u32), shifted: &mut bool, held: (u32, u32, u32)) {
        if std::mem::take(shifted) {
            self.keyboard.key(self.time(), SHIFT, 0);
        }
        if *told != held {
            *told = held;
            self.keyboard.modifiers(held.0, 0, held.1, held.2);
        }
    }

    fn type_others(&mut self, text: &str) {
        if self.typist.is_none() {
            let (keyboards, seat, handle) = &self.makes;
            self.typist = Some(Typist {
                connection: self.connection.clone(),
                keyboard: keyboards.create_virtual_keyboard(seat, handle, ()),
                characters: Vec::new(),
                group: 0,
                turn: self.terms.turn.clone(),
                locked: self.terms.locked.clone(),
            });
        }
        if let Some(typist) = self.typist.as_mut() {
            if let Err(error) = typist.type_text(text, self.started) {
                warn!("Text couldn't be typed here: {error:#}");
            }
        }
    }

    // Omarchy's own shortcuts stand in for the Mac's; what it has none for is said to be off here.
    fn act(&mut self, action: SystemAction) {
        match action {
            SystemAction::Apps => self.chord(&[SUPER, ALT], 57),
            SystemAction::NotificationCenter => self.chord(&[SUPER, ALT, SHIFT], 51),
            SystemAction::DesktopRight | SystemAction::DesktopLeft => {
                // Super and a turn of the wheel go through the workspaces.
                let turn = if action == SystemAction::DesktopRight { 100 } else { -100 };
                let pressed = !self.keys.contains(&SUPER);
                self.key(SUPER, true);
                self.scrolled(0, turn, true);
                if pressed {
                    self.key(SUPER, false);
                }
            }
            other => {
                let _ = self.terms.say.send(ControlMessage::ActionOff(other));
            }
        }
    }

    // Moves the pointer by nothing. It counts as input here, which keeps the display on, and brings back one that is
    // off; a word from the keyboard would too, but changes the layout under a person typing here. A locked computer's
    // display is left to go off.
    fn stay_awake(&self) {
        if !self.is_locked() {
            self.presence.motion(self.time(), 0.0, 0.0);
            self.presence.frame();
        }
    }

    // Asked again just before the key, as putting them on the clipboard takes a while.
    fn paste(&mut self, paste: Paste) {
        let pasted = if !(paste.goes)() {
            Pasted::Stopped
        } else if !self.copies.take(&paste.copy) {
            Pasted::NotWritten
        } else {
            std::thread::sleep(COPY_SETTLES);
            if (paste.goes)() {
                self.post_paste();
                Pasted::Pasted
            } else {
                Pasted::Copied
            }
        };
        let _ = paste.done.send(pasted);
    }

    // Super and V, which the viewer doesn't send for files. Any other modifier it holds is up meanwhile, and a V it
    // holds comes up first.
    fn post_paste(&mut self) {
        let v = self.strokes.get(&'v').map_or(V, |stroke| stroke.key);
        let others: Vec<u32> = self.keys.iter().copied().filter(|key| is_modifier(*key) && *key != SUPER).collect();
        others.iter().for_each(|key| self.key(*key, false));
        self.release(v);
        self.chord(&[SUPER], v);
        others.iter().for_each(|key| self.key(*key, true));
    }

    // The viewer's own pointer is where the files are let go then, and stays there until it moves.
    fn land(&self, landing: Landing) {
        // A button held is let go with them, and a modifier changes what they do. Nothing is dropped on a display the
        // viewer was never shown.
        let is_free = self.place != 0 && self.buttons.is_empty() && !self.holds_modifier();
        let is_taken = is_free && (landing.goes)() && {
            let dropped =
                Drags::on(self.display).and_then(|drags| drags.drop(&landing.files, landing.at, &landing.goes));
            dropped.unwrap_or_else(|error| {
                warn!("Files couldn't be let go here: {error:#}");
                false
            })
        };
        let _ = landing.done.send(is_taken);
    }

    // The pointer left the picture with the button held. What a drag holds is looked at on a thread of its own, as the
    // program it came from says so in its own time.
    fn look_at_drag(&mut self) {
        if !self.buttons.contains(&BUTTONS[0])
            || self.is_carried_out
            || self.looks.as_ref().is_some_and(|looks| !looks.is_finished())
        {
            return;
        }
        let (display, orders, press) = (self.display, self.orders.clone(), self.presses);
        self.looks = Some(std::thread::spawn(move || {
            let files = Drags::on(display).and_then(Drags::held).unwrap_or_else(|error| {
                warn!("A drag out of the picture couldn't be looked at: {error:#}");
                None
            });
            if let Some((files, items)) = files.and_then(|files| drag_items(&files).map(|items| (files, items))) {
                let _ = orders.send(Order::CarriedOut(files, items, press));
            }
        }));
    }

    fn carried_out(&mut self, files: Vec<PathBuf>, items: Vec<DragItem>, press: u64) {
        // Let go meanwhile, it dropped here.
        if self.presses == press && self.buttons.contains(&BUTTONS[0]) && !self.is_locked() {
            self.is_carried_out = true;
            let _ = self.terms.say.send(self.terms.offers.stand_drag(files, items));
        }
    }

    // The drag ends with nothing here taking what it holds, as the viewer let it go elsewhere.
    fn end_drag(&mut self) {
        self.is_carried_out = false;
        let left = Drags::on(self.display).and_then(|drags| {
            drags.leave(|| {
                self.button(0, false);
                let _ = self.connection.flush();
            })
        });
        if let Err(error) = left {
            warn!("A drag couldn't be ended: {error:#}");
        }
    }

    fn is_locked(&self) -> bool {
        self.terms.locked.load(Ordering::Relaxed)
    }

    fn post(&mut self, message: InputMessage) {
        // Nothing reaches a locked computer. A let go is still answered: the device waits to hear what was copied here.
        if self.is_locked() && !matches!(message, InputMessage::LetGo) {
            return;
        }
        match message {
            InputMessage::Key { code, down, modifiers, .. } => self.typed(code, down, modifiers),
            InputMessage::Pointer { x, y, place, .. } => {
                if place == self.place {
                    self.moved(x, y);
                }
            }
            InputMessage::Click { button, down, x, y, place, .. } => {
                if place == self.place {
                    self.moved(x, y);
                    self.button(button, down);
                } else if !down {
                    // One for a display shown before lands nowhere, but still lets its button go.
                    self.button(button, false);
                }
            }
            InputMessage::Scroll { dx, dy, lines, place, .. } => {
                if place == self.place {
                    self.scrolled(dx, dy, lines);
                }
            }
            InputMessage::TypedText { text, .. } => self.text(&text),
            InputMessage::Paste { text, code, down, modifiers, .. } => {
                self.copies.give(&text);
                std::thread::sleep(COPY_SETTLES);
                if !self.is_locked() {
                    self.typed(code, down, modifiers);
                }
            }
            InputMessage::Clipboard(text) => self.copies.give(&text),
            InputMessage::SystemAction { action, .. } => self.act(action),
            InputMessage::LetGo => {
                self.let_go();
                self.copies.let_go();
            }
            InputMessage::DraggedOut => self.look_at_drag(),
            // A password is `unlock`'s, and the picture hears of frames itself.
            InputMessage::Unlock { .. } | InputMessage::FrameAck { .. } => {}
        }
    }

    /// Types a password at the lock screen and sends it, all of it in one go: each key only while this computer is
    /// locked and the viewer may unlock it, as the compositor and the person here say just before it, so none lands on
    /// what is behind. One cut off is taken back. One with a character no key here types isn't begun, nor is any from a
    /// viewer that may not unlock this computer.
    fn unlock(&mut self, password: &str, queue: &mut EventQueue<Seat>, seat: &mut Seat) -> Result<()> {
        let goes = |held: &Self| *held.terms.may_unlock.borrow() && !held.terms.turn.is_stopped();
        let strokes: Option<Vec<Stroke>> = password.chars().map(|typed| self.strokes.get(&typed).copied()).collect();
        let Some(strokes) = strokes.filter(|_| goes(self)) else {
            return Ok(());
        };
        // Escape empties the field of what a try before or a key somebody leaned on left in it. It goes first, as a
        // display that is off, or a field not shown yet, may keep the first key to itself.
        let (escape, enter) = (Stroke { key: ESCAPE, group: 0, held: 0 }, Stroke { key: RETURN, group: 0, held: 0 });
        for stroke in [escape].into_iter().chain(strokes).chain([enter]) {
            queue.roundtrip(seat).context("asking the compositor whether this computer is locked")?;
            if !seat.is_locked {
                break;
            }
            let goes = goes(self);
            let Stroke { key, group, held } = if goes { stroke } else { escape };
            self.keyboard.modifiers(held, 0, NUM_BIT, group);
            for state in [1, 0] {
                self.keyboard.key(self.time(), key, state);
            }
            if !goes {
                break;
            }
        }
        self.tell();
        Ok(())
    }
}

// Reads whatever the compositor sent without waiting, so its side never fills up.
fn drain(queue: &mut EventQueue<Seat>, seat: &mut Seat) -> Result<()> {
    queue.flush().context("writing to the compositor")?;
    if let Some(guard) = queue.prepare_read() {
        let mut fd = libc::pollfd { fd: guard.connection_fd().as_raw_fd(), events: libc::POLLIN, revents: 0 };
        if unsafe { libc::poll(&mut fd, 1, 0) } > 0 {
            guard.read().context("reading from the compositor")?;
        }
    }
    queue.dispatch_pending(seat).context("reading the compositor's events")?;
    Ok(())
}

fn run(orders: Sender<Order>, ordered: Receiver<Order>, terms: Terms) -> Result<()> {
    let connection = Connection::connect_to_env().context("connecting to the Wayland compositor")?;
    let (globals, mut queue) = registry_queue_init::<Seat>(&connection).context("reading the compositor's globals")?;
    let handle = queue.handle();
    let seat: wl_seat::WlSeat = globals.bind(&handle, 1..=7, ()).context("the compositor has no seat")?;
    let pointers: zwlr_virtual_pointer_manager_v1::ZwlrVirtualPointerManagerV1 = globals
        .bind(&handle, 2..=2, ())
        .context("the compositor takes no virtual pointer (wlr-virtual-pointer version 2)")?;
    let keyboards: zwp_virtual_keyboard_manager_v1::ZwpVirtualKeyboardManagerV1 = globals
        .bind(&handle, 1..=1, ())
        .context("the compositor takes no virtual keyboard (virtual-keyboard-unstable-v1)")?;
    // Heard on this connection too, for a password's keys: what the compositor says here of the lock is in order with
    // them.
    if let Ok(notifier) = globals.bind::<HyprlandLockNotifierV1, _, _>(&handle, 1..=1, ()) {
        notifier.get_lock_notification(&handle, ());
    }

    // The layout comes from the seat's own keyboard, so a key here types what the same key types at this computer.
    // A computer with no keyboard plugged in has no layout to give, and is typed on in the US one.
    let mut state = Seat::default();
    queue.roundtrip(&mut state).context("asking the compositor what its seat has")?;
    let keyboard = keyboards.create_virtual_keyboard(&seat, &handle, ());
    let strokes = if state.has_keyboard {
        let _own = seat.get_keyboard(&handle, ());
        queue.roundtrip(&mut state).context("asking the compositor for its keyboard")?;
        queue.roundtrip(&mut state).context("asking the compositor for its layout")?;
        let (keymap, size) = state.keymap.take().context("the compositor gave no keyboard layout")?;
        keyboard.keymap(wl_keyboard::KeymapFormat::XkbV1 as u32, keymap.as_fd(), size);
        strokes(&layout_text(keymap, size).unwrap_or_default())
    } else {
        let (file, size) = layout_file(US_LAYOUT)?;
        keyboard.keymap(wl_keyboard::KeymapFormat::XkbV1 as u32, file.as_fd(), size);
        queue.roundtrip(&mut state).context("handing the compositor a layout")?;
        strokes(US_LAYOUT)
    };
    if strokes.is_empty() {
        warn!("This computer's keyboard layout couldn't be read; text is typed on a layout made for it");
    }

    let copies = Copies::start(terms.say.clone(), terms.handheld, terms.locked.clone(), terms.offers.clone())?;
    let mut held = Held {
        keyboard,
        pointer: pointers.create_virtual_pointer(Some(&seat), &handle, ()),
        presence: pointers.create_virtual_pointer(Some(&seat), &handle, ()),
        keys: BTreeSet::new(),
        buttons: BTreeSet::new(),
        is_caps: false,
        as_control: None,
        shortcuts: Shortcuts::read(),
        started: Instant::now(),
        display: 0,
        place: 0,
        looks: None,
        is_carried_out: false,
        presses: 0,
        orders,
        strokes,
        typist: None,
        makes: (keyboards.clone(), seat.clone(), handle.clone()),
        connection: connection.clone(),
        copies,
        terms,
    };
    held.stay_awake();
    let mut said_awake = Instant::now();
    drain(&mut queue, &mut state)?;

    loop {
        // Counted from the last time, not from the last order, as many orders are no input here.
        let order = match ordered.recv_timeout(AWAKE.saturating_sub(said_awake.elapsed())) {
            Ok(order) => order,
            Err(RecvTimeoutError::Timeout) => {
                held.stay_awake();
                said_awake = Instant::now();
                drain(&mut queue, &mut state)?;
                continue;
            }
            Err(RecvTimeoutError::Disconnected) => break,
        };
        // Stopped here: what still waits to be posted isn't.
        if held.terms.turn.is_stopped() {
            break;
        }
        match order {
            Order::Post(InputMessage::Unlock { mut text, .. }) => {
                let typed = held.unlock(&text, &mut queue, &mut state);
                crate::wipe(&mut text);
                typed?;
            }
            Order::Post(message) => held.post(message),
            Order::Show(display, place) => {
                if held.place != place {
                    (held.display, held.place) = (display, place);
                    held.let_go();
                    let output = screen::output(&globals, display, &mut queue, &mut state)?;
                    held.pointer.destroy();
                    held.pointer =
                        pointers.create_virtual_pointer_with_output(Some(&seat), output.as_ref(), &handle, ());
                }
            }
            Order::TellPace => {
                // A Mac's keys are held here as they are there, and repeat as this computer's own do: it sends no
                // repeats. A seat with no keyboard has no pace to tell, and an iPhone keeps the one it begins with.
                let here = state.repeats.map(|(rate, delay)| pace(rate, delay));
                if let Some(told) = if held.terms.handheld { here } else { Some(pace(0, 0)) } {
                    let _ = held.terms.say.send(told);
                }
            }
            Order::Paste(paste) => held.paste(paste),
            Order::Land(landing) => held.land(landing),
            Order::CarriedOut(files, items, press) => held.carried_out(files, items, press),
            Order::ReleaseKeys => held.let_keys_go(),
            Order::Release => held.let_go(),
            Order::Stop => break,
        }
        drain(&mut queue, &mut state)?;
    }
    held.let_go();
    queue.flush().context("writing to the compositor")?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::{
        CAPS_BIT, CHARACTER_KEYS, Injector, LEVEL3_BIT, NUM_BIT, SHIFT_BIT, Stroke, US_LAYOUT, kin, layout, letter,
        linux_key, pace, strokes, us_key,
    };
    use crate::wire::{ControlMessage, InputMessage};
    use std::sync::atomic::{AtomicU32, Ordering};
    use std::sync::{Arc, mpsc::channel};
    use xkbcommon::xkb;

    #[test]
    fn what_is_under_a_place_may_be_another_thing_after_a_press_or_another_display_but_not_after_a_move() {
        let injector = Injector { orders: channel().0, acts: Arc::default(), place: AtomicU32::new(0) };
        let click = |down| InputMessage::Click { button: 0, down, count: 1, x: 0, y: 0, sent: 0, place: 1 };
        let key = |down| InputMessage::Key { code: 0, down, modifiers: 0, sent: 0 };
        injector.show(0, 1);
        assert_eq!(injector.acts().load(Ordering::Relaxed), 1);
        injector.show(0, 1);
        injector.post(InputMessage::Pointer { x: 0, y: 0, buttons: 0, sent: 0, place: 1 });
        injector.post(click(false));
        injector.post(key(false));
        injector.copy(String::new());
        assert_eq!(injector.acts().load(Ordering::Relaxed), 1);
        injector.post(click(true));
        injector.post(key(true));
        assert_eq!(injector.acts().load(Ordering::Relaxed), 3);
    }

    #[test]
    fn the_pace_told_is_one_the_wire_takes() {
        let told = |rate, delay| match pace(rate, delay) {
            ControlMessage::KeyRepeatPace { delay_us, interval_us } => (delay_us, interval_us),
            other => panic!("{other:?}"),
        };
        assert_eq!(told(60, 250), (250_000, 16_666));
        assert_eq!(told(0, 600), (0, 0), "keys that don't repeat here");
        assert_eq!(told(2000, 0), (1_000, 1_000));
        assert_eq!(told(1, 100_000), (60_000_000, 1_000_000));
    }

    #[test]
    fn a_character_is_the_us_key_that_types_it() {
        assert_eq!(us_key('c'), Some((46, false)));
        assert_eq!(us_key('C'), Some((46, true)));
        assert_eq!(us_key('1'), Some((2, false)));
        assert_eq!(us_key('?'), Some((53, true)));
        assert_eq!(us_key('\\'), Some((43, false)));
        assert_eq!(us_key(' '), Some((57, false)));
        assert_eq!(us_key('é'), None);
    }

    #[test]
    fn a_letter_is_the_one_its_key_types_here() {
        assert_eq!(letter(&strokes(US_LAYOUT), 44), Some('z'));
        let german = strokes(&US_LAYOUT.replace("pc+us+", "pc+de+"));
        assert_eq!((letter(&german, 44), letter(&german, 21)), (Some('y'), Some('z')));
        // A layout with no Latin letters goes by the key's place.
        assert_eq!(letter(&strokes(&US_LAYOUT.replace("pc+us+", "pc+ru+")), 44), Some('z'));
        assert_eq!(letter(&strokes(US_LAYOUT), 2), None);
        // Where a US keyboard has "e", Dvorak has a full stop.
        assert_eq!(letter(&strokes(&US_LAYOUT.replace("pc+us+", "pc+us(dvorak)+")), 18), None);
    }

    #[test]
    fn the_locks_told_make_capitals_and_digits() {
        let context = xkb::Context::new(xkb::CONTEXT_NO_FLAGS);
        let keymap = xkb::Keymap::new_from_string(
            &context,
            US_LAYOUT.to_owned(),
            xkb::KEYMAP_FORMAT_TEXT_V1,
            xkb::KEYMAP_COMPILE_NO_FLAGS,
        )
        .unwrap();
        let mut state = xkb::State::new(&keymap);
        state.update_mask(0, 0, NUM_BIT | CAPS_BIT, 0, 0, 0);
        assert_eq!(state.key_get_utf8(xkb::Keycode::new(30 + 8)), "A");
        assert_eq!(state.key_get_utf8(xkb::Keycode::new(79 + 8)), "1");
    }

    #[test]
    fn the_typing_layout_puts_its_characters_on_the_character_keys() {
        let mut characters = vec!['é', 'ქ'];
        characters.resize(CHARACTER_KEYS.len(), 'x');
        characters.push('😀');
        let text = layout(&characters);
        // The first two go on the first two character keys, and the forty-ninth on the first again, a group on.
        assert!(text.contains("<K41> = 49;") && text.contains("<K86> = 94;"));
        assert!(text.contains("key <K41> { symbols[Group1] = [U00E9], symbols[Group2] = [U1F600] };"));
        assert!(text.contains("key <K2> { symbols[Group1] = [U10E5] };"));
        // No character is on a key that is Escape, Tab, Return or a modifier to a program that goes by the key.
        for key in [1, 14, 15, 28, 29, 42, 54, 56, 57, 58] {
            assert!(!text.contains(&format!("<K{key}> =")), "key {key}");
        }
    }

    #[test]
    fn the_typing_layout_is_one_a_compositor_can_read() {
        let characters: Vec<char> = "é’…😀ქжЖ".chars().chain(('\u{0400}'..'\u{04b7}').filter(|c| c.is_alphabetic())).collect();
        let context = xkb::Context::new(xkb::CONTEXT_NO_FLAGS);
        let keymap = xkb::Keymap::new_from_string(
            &context,
            layout(&characters),
            xkb::KEYMAP_FORMAT_TEXT_V1,
            xkb::KEYMAP_COMPILE_NO_FLAGS,
        )
        .expect("the layout compiles");
        let mut state = xkb::State::new(&keymap);
        for (place, character) in characters.iter().enumerate() {
            state.update_mask(0, 0, 0, 0, 0, (place / CHARACTER_KEYS.len()) as u32);
            let key = xkb::Keycode::new(CHARACTER_KEYS[place % CHARACTER_KEYS.len()] + 8);
            assert_eq!(char::from_u32(state.key_get_utf32(key)), Some(*character), "place {place}");
        }
    }

    #[test]
    fn a_character_the_layout_has_is_typed_with_its_own_key() {
        let us = strokes(US_LAYOUT);
        assert_eq!(us.get(&'a'), Some(&Stroke { key: 30, group: 0, held: 0 }));
        assert_eq!(us.get(&'A'), Some(&Stroke { key: 30, group: 0, held: SHIFT_BIT }));
        assert_eq!(us.get(&'?'), Some(&Stroke { key: 53, group: 0, held: SHIFT_BIT }));
        assert_eq!(us.get(&' '), Some(&Stroke { key: 57, group: 0, held: 0 }));
        assert_eq!(us.get(&'é'), None);
        assert_eq!(us.get(&'\u{1b}'), None);

        // On a German keyboard an at sign takes AltGr.
        let german = strokes(&US_LAYOUT.replace("pc+us+", "pc+de+"));
        assert_eq!(german.get(&'@'), Some(&Stroke { key: 16, group: 0, held: LEVEL3_BIT }));

        // A second layout's characters are typed in its group, and the first layout's stay where they were.
        let context = xkb::Context::new(xkb::CONTEXT_NO_FLAGS);
        let both = xkb::Keymap::new_from_names(
            &context,
            "evdev",
            "pc105",
            "us,ge",
            ",",
            Some("grp:caps_toggle".to_owned()),
            xkb::KEYMAP_COMPILE_NO_FLAGS,
        )
        .expect("the US and Georgian layouts are installed");
        let both = strokes(&both.get_as_string(xkb::KEYMAP_FORMAT_TEXT_V1));
        assert_eq!(both.get(&'q'), Some(&Stroke { key: 16, group: 0, held: 0 }));
        assert_eq!(both.get(&'ქ'), Some(&Stroke { key: 16, group: 1, held: 0 }));
        assert_eq!(both.get(&'Q'), Some(&Stroke { key: 16, group: 0, held: SHIFT_BIT }));
    }

    #[test]
    fn a_letter_brings_the_letters_around_it() {
        let cyrillic = kin('ж');
        assert!(cyrillic.contains(&'а') && cyrillic.contains(&'я') == false && cyrillic.contains(&'з'));
        assert!(!cyrillic.contains(&'ж'));
        assert!(kin('😀').is_empty() && kin('’').is_empty() && kin('中').is_empty());
    }
    use crate::keymap::{CmdKeyMode, to_macos_keycode};
    use winit::keyboard::KeyCode;

    #[test]
    fn a_key_sent_from_a_mac_is_the_key_at_the_same_place_here() {
        // The viewer's table goes from a place on the keyboard to the Mac's number; coming back must land on the
        // same place, here by Linux's number for it.
        for (place, linux) in [
            (KeyCode::KeyA, 30),
            (KeyCode::KeyZ, 44),
            (KeyCode::Digit6, 7),
            (KeyCode::Enter, 28),
            (KeyCode::Backspace, 14),
            (KeyCode::ArrowUp, 103),
            (KeyCode::F5, 63),
            (KeyCode::Slash, 53),
        ] {
            let mac = to_macos_keycode(place, CmdKeyMode::Super).expect("the viewer knows this key");
            assert_eq!(linux_key(mac), Some(linux), "{place:?}");
        }
    }
}
