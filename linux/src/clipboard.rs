//! Wayland clipboard integration using `wl-copy` / `wl-paste` (standard on Omarchy/Hyprland).

use crate::output::output;
use crate::wire::CLIPBOARD_MAX_BYTES;
use std::io::Write;
use std::process::{Command, Stdio};
use std::time::Duration;

// A program hands over what was copied in it itself, so one that is stuck never does. Not measured: a look asks three
// times at most, so even a let go that waits for the look before it is answered in 12 s, within the 15 s a Mac waits.
const LIMIT: Duration = Duration::from_secs(2);
// The types a copy is offered in: a few dozen short lines at most.
const TYPES_MOST: usize = 64 * 1024;
// How a password manager marks what it copied, by the sign KDE's clipboard goes by.
const PRIVATE: &str = "x-kde-passwordManagerHint";
const TEXT: [&str; 4] = ["text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING"];

/// The text copied on this computer, up to Echo's 256 KiB.
pub fn read_text() -> Option<String> {
    read_as(text_type(&types()?)?)
}

/// The text copied on this computer, to send to another; none for what a password manager copied.
pub fn read_shareable_text() -> Option<String> {
    let offered = types()?;
    let text = read_as(text_type(&offered)?)?;
    // Asked before and after, as something else may have been copied while the text was read.
    (!is_private(&offered) && !is_private(&types()?)).then_some(text)
}

fn read_as(kind: &str) -> Option<String> {
    let text = output("wl-paste", &["--no-newline", "--type", kind], CLIPBOARD_MAX_BYTES, LIMIT)?;
    String::from_utf8(text).ok().filter(|text| !text.is_empty())
}

fn types() -> Option<String> {
    String::from_utf8(output("wl-paste", &["--list-types"], TYPES_MOST, LIMIT)?).ok()
}

fn is_private(offered: &str) -> bool {
    offered.lines().any(|line| line == PRIVATE)
}

// The type to ask for text as, of those a copy is offered in.
fn text_type(offered: &str) -> Option<&'static str> {
    TEXT.into_iter().find(|kind| offered.lines().any(|line| line == *kind))
}

/// Writes plain UTF-8 text received from the Mac into the local Linux clipboard.
pub fn write_text(text: &str) {
    let Ok(mut child) = Command::new("wl-copy")
        .args(["--type", "text/plain;charset=utf-8"])
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
    else {
        return;
    };
    if let Some(mut stdin) = child.stdin.take() {
        let _ = stdin.write_all(text.as_bytes());
    }
    // `wl-copy` forks to serve Wayland selections and exits the parent quickly.
    let _ = child.wait();
}

#[cfg(test)]
mod tests {
    use super::{is_private, text_type};

    #[test]
    fn a_copy_is_read_only_as_plain_text() {
        assert_eq!(text_type("text/plain\ntext/plain;charset=utf-8\nSTRING\n"), Some("text/plain;charset=utf-8"));
        assert_eq!(text_type("image/png\ntext/html\n"), None);
    }

    #[test]
    fn what_a_password_manager_copied_is_private() {
        assert!(is_private("text/plain\nx-kde-passwordManagerHint\n"));
        assert!(!is_private("text/plain\n"));
    }
}
