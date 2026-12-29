//! The colour that says this computer is controlling another: the one picked in Echo's settings, and with none
//! picked, the accent of the Omarchy theme. The window's other part and the bar read the same two files.

use crate::paint::Ink;
use std::env;
use std::fs;
use std::path::PathBuf;

/// The colour, and what is read on it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Tone {
    pub fill: Ink,
    pub ink: Ink,
}

/// The accent where no theme gives one.
const ACCENT: Ink = Ink::rgb(0x007aff);

impl Tone {
    pub fn load() -> Self {
        let fill = match chosen().as_str() {
            "blue" => Ink::rgb(0x0091ff),
            "purple" => Ink::rgb(0xdb34f2),
            "pink" => Ink::rgb(0xff375f),
            "red" => Ink::rgb(0xff4245),
            "orange" => Ink::rgb(0xff9230),
            "yellow" => Ink::rgb(0xffd600),
            "green" => Ink::rgb(0x30d158),
            "graphite" => Ink::rgb(0x98989d),
            _ => theme_accent().unwrap_or(ACCENT),
        };
        Self {
            fill,
            ink: fill.ink_on(),
        }
    }
}

fn home() -> Option<PathBuf> {
    env::var_os("HOME").filter(|home| !home.is_empty()).map(PathBuf::from)
}

/// The colour's name in Echo's settings; `system` where there is none.
fn chosen() -> String {
    let path = env::var_os("ECHO_SETTINGS")
        .filter(|path| !path.is_empty())
        .map(PathBuf::from)
        .or_else(|| {
            let config = env::var_os("XDG_CONFIG_HOME")
                .filter(|path| !path.is_empty())
                .map(PathBuf::from)
                .or_else(|| home().map(|home| home.join(".config")))?;
            Some(config.join("echo-linux/settings.json"))
        });
    path.and_then(|path| fs::read_to_string(path).ok())
        .and_then(|text| serde_json::from_str::<serde_json::Value>(&text).ok())
        .and_then(|settings| settings.get("statusColor")?.as_str().map(str::to_owned))
        .unwrap_or_else(|| "system".to_owned())
}

fn theme_accent() -> Option<Ink> {
    let theme = home()?.join(".local/state/omarchy/current/theme/colors.toml");
    let text = fs::read_to_string(theme).ok()?;
    named(&text, "accent").or_else(|| named(&text, "color4"))
}

/// The colour a theme gives under a name: `name = "#rrggbb"`.
fn named(text: &str, name: &str) -> Option<Ink> {
    text.lines().find_map(|line| {
        let (key, value) = line.split_once('=')?;
        if key.trim() != name {
            return None;
        }
        let value = value.trim().trim_start_matches(['"', '\'']);
        Ink::parse(value.get(..7)?)
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_theme_gives_its_accent() {
        let theme = "background = \"#101216\"\naccent = \"#77baf3\"\ncolor4 = '#123456' # blue\n";
        assert_eq!(named(theme, "accent"), Some(Ink::rgb(0x77baf3)));
        assert_eq!(named(theme, "color4"), Some(Ink::rgb(0x123456)));
        assert_eq!(named(theme, "color5"), None);
        assert_eq!(named("accent = blue", "accent"), None);
    }
}
