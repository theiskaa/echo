//! Which letters Super is a shortcut with on this computer. A Mac's Command is Super here, so ⌘F does what Super+F does
//! on Omarchy; with a letter nothing here uses, ⌘ is Control, as programs here have it: ⌘Z undoes.

use crate::inject::{SHIFT_BIT, SUPER_BIT};
use crate::output::output;
use std::time::Duration;

// A key waits for Hyprland's answer, so the wait is kept near what a person begins to notice. Not measured.
const LIMIT: Duration = Duration::from_millis(300);
// Its shortcuts take some 200 bytes each, and Omarchy has about two hundred.
const MOST: usize = 1024 * 1024;

/// A shortcut: its modifiers, as Hyprland's mask and a keyboard layout's have them, and its key, by name or by number.
struct Shortcut {
    modifiers: u32,
    key: String,
}

pub struct Shortcuts(Vec<Shortcut>);

impl Shortcuts {
    /// The shortcuts Hyprland has now; none where another compositor runs.
    pub fn read() -> Option<Self> {
        // Not as JSON, which Hyprland 0.56 writes broken.
        let listed = output("hyprctl", &["binds"], MOST, LIMIT).ok()?;
        Some(Self::parse(&String::from_utf8_lossy(&listed))).filter(|shortcuts| !shortcuts.0.is_empty())
    }

    fn parse(listed: &str) -> Self {
        let mut shortcuts: Vec<Shortcut> = Vec::new();
        for line in listed.lines() {
            if line.starts_with("bind") {
                shortcuts.push(Shortcut { modifiers: 0, key: String::new() });
            }
            let said = line.trim_start().split_once(": ");
            let (Some(shortcut), Some((name, value))) = (shortcuts.last_mut(), said) else {
                continue;
            };
            match name {
                "modmask" => shortcut.modifiers = value.parse().unwrap_or(0),
                // One made in Lua names its modifiers too: "SUPER + F".
                "key" => shortcut.key = value.rsplit(" + ").next().unwrap_or(value).to_lowercase(),
                "keycode" if value != "0" => shortcut.key = format!("code:{value}"),
                _ => {}
            }
        }
        Self(shortcuts)
    }

    /// Whether this letter, whose key Linux numbers `key`, is left to programs with these modifiers: Super alone or
    /// with Shift, and no shortcut here.
    pub fn leaves(&self, modifiers: u32, letter: char, key: u32) -> bool {
        let (name, code) = (letter.to_string(), format!("code:{}", key + 8));
        let takes = |taken: &Shortcut| taken.modifiers == modifiers && (taken.key == name || taken.key == code);
        modifiers & !SHIFT_BIT == SUPER_BIT && !self.0.iter().any(takes)
    }
}

/// Whether the window in front may be a terminal, by the tag Omarchy gives them: Control+Z there stops the program in
/// it, so one that can't be asked about counts as one.
pub fn in_terminal() -> bool {
    let window = output("hyprctl", &["activewindow"], MOST, LIMIT).ok();
    window.is_none_or(|window| is_terminal(&String::from_utf8_lossy(&window)))
}

fn is_terminal(window: &str) -> bool {
    let tags = window.lines().find_map(|line| line.trim_start().strip_prefix("tags: ")).unwrap_or_default();
    tags.split(',').any(|tag| tag.trim().trim_end_matches('*') == "terminal")
}

#[cfg(test)]
mod tests {
    use super::*;

    const LISTED: &str = "bindd\n\tmodmask: 64\n\tsubmap: \n\tkey: F\n\tkeycode: 0\n\tcatchall: false\n\
        \tdescription: Full screen\n\tdispatcher: fullscreen\n\targ: 0\n\n\
        bindd\n\tmodmask: 64\n\tsubmap: \n\tkey: SUPER + T\n\tkeycode: 0\n\tdispatcher: __lua\n\targ: 12\n\n\
        bindd\n\tmodmask: 65\n\tsubmap: \n\tkey: \n\tkeycode: 52\n\tdispatcher: exec\n\targ: key: Z\n\n";

    #[test]
    fn a_letter_no_shortcut_takes_with_exactly_these_modifiers_is_left() {
        let shortcuts = Shortcuts::parse(LISTED);
        assert!(!shortcuts.leaves(64, 'f', 33));
        assert!(!shortcuts.leaves(64, 't', 20));
        assert!(shortcuts.leaves(64, 'z', 44));
        assert!(!shortcuts.leaves(65, 'z', 44), "taken by its key's number");
        assert!(shortcuts.leaves(65, 'f', 33));
    }

    #[test]
    fn a_letter_with_option_or_control_is_never_left() {
        let shortcuts = Shortcuts::parse(LISTED);
        for modifiers in [0, 1, 4, 64 + 4, 64 + 8] {
            assert!(!shortcuts.leaves(modifiers, 'z', 44), "{modifiers}");
        }
    }

    #[test]
    fn a_window_tagged_as_a_terminal_is_one() {
        assert!(is_terminal("Window 5a -> foot:\n\tclass: foot\n\ttags: floating, terminal*\n\tpid: 1\n"));
        assert!(!is_terminal("Window 5a -> terminal:\n\tclass: terminal\n\ttags: \n\tpid: 1\n"));
    }
}
