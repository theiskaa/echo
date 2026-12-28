//! The Macs this computer can open, listed as Echo on a Mac lists them (`Sources/EchoLink/Finding`): the paired ones
//! always, then any other found once it answers as sharing. A Mac is looked for where Echo's own viewers look: among
//! the tailnet's Macs, and on the local network by Echo's Bonjour service. Each place found is asked whether Echo
//! shares there, which asks nothing of the person at that Mac, and the key it answers with says which Mac it is. So
//! a Mac found at three places is one row, opened where it answered, and a place nothing answers at is no row.

use crate::announce::SERVICE;
use crate::identity::{Identity, KeyHash, PairedMac, PairedStore};
use crate::tailscale;
use crate::transport::EchoLink;
use anyhow::Result;
use serde::Serialize;
use std::collections::HashMap;
use std::net::{IpAddr, SocketAddr};
use std::process::Stdio;
use std::sync::Arc;
use std::time::Duration;
use tokio::io::AsyncReadExt;
use tokio::task::JoinSet;

// How long a place is given to answer, as Echo's viewers give one.
const ASK_LIMIT: Duration = Duration::from_secs(3);
// Avahi says what it has heard so far and leaves, which takes it a second. It waits 5 seconds for one that left the
// network without a word: those that answered are listed without it.
const HEAR_LIMIT: Duration = Duration::from_secs(4);
// A local network has a few Macs: more adverts than this, as a hostile network could send, are not listed.
const HEARD_MOST: usize = 32;
// How every name of a Mac on the local network ends.
const LOCAL_SUFFIX: &str = ".local";

/// Where a Mac was found, which says how it is reached.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Route {
    /// On this computer's local network.
    Network,
    /// On the person's tailnet.
    Tailnet,
}

/// A place a Mac may answer at.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Place {
    /// The Mac's name there: as it announces itself, or as its tailnet calls it.
    pub name: String,
    /// The address the Mac is known by there.
    pub address: String,
    /// What is dialled to reach it: that address, or the number it stands for where that is already known.
    pub dial: String,
    pub route: Route,
}

/// A Mac as the list shows it.
#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Found {
    /// Its name: as paired, else as found.
    pub name: String,
    /// The address it is remembered by.
    pub address: String,
    /// Where it answers now; none for a Mac that doesn't.
    pub dial: Option<String>,
    /// How it is reached there.
    pub route: Option<Route>,
    /// The key it was paired with, else the key it answered with.
    pub key: Option<String>,
    pub paired: bool,
    /// Whether it answered as sharing; none while a place it may be at hasn't answered yet.
    pub sharing: Option<bool>,
    /// Whether a paired Mac's address answered with another key: Echo was installed there again, or it is another
    /// Mac.
    pub other_key: bool,
    /// When a paired Mac was last opened from here, in seconds since 1970.
    pub opened: Option<u64>,
}

/// What each place dialled answered: the key Echo shares with there, or none for a place that gave no answer. A
/// place not asked yet isn't in it.
pub type Answers = HashMap<String, Option<KeyHash>>;

/// Whether two addresses name one place.
pub fn same(one: &str, other: &str) -> bool {
    one.trim_end_matches('.').eq_ignore_ascii_case(other.trim_end_matches('.'))
}

// The local network before the tailnet: a Mac on both is nearest there.
fn nearest<'a>(places: impl Iterator<Item = &'a Place>) -> Option<&'a Place> {
    let places: Vec<&Place> = places.collect();
    places.iter().find(|place| place.route == Route::Network).or(places.first()).copied()
}

/// The list: each paired Mac where it answers with its key, or as away; then every other Mac that answered, one row
/// for each key.
pub fn listed(paired: &[PairedMac], places: &[Place], answers: &Answers) -> Vec<Found> {
    let answered = |place: &Place| answers.get(&place.dial).copied().flatten();
    let waiting = places.iter().any(|place| !answers.contains_key(&place.dial));
    let known = |key: KeyHash| paired.iter().any(|mac| mac.key_hash == key.to_hex());

    let mut list: Vec<Found> = paired
        .iter()
        .map(|mac| {
            let there = nearest(places.iter().filter(|place| answered(place).is_some_and(|key| key.to_hex() == mac.key_hash)));
            // Its own address answering with a key that is no paired Mac's: it is said, where "away" would be a dead end.
            let other = places.iter().find(|place| same(&place.address, &mac.address) && answered(place).is_some_and(|key| !known(key)));
            let at = there.or(other);
            Found {
                name: mac.name.clone(),
                address: mac.address.clone(),
                dial: at.map(|place| place.dial.clone()),
                route: at.map(|place| place.route),
                key: Some(mac.key_hash.clone()),
                paired: true,
                // Any place still to answer may be where it is.
                sharing: if at.is_some() { Some(true) } else if waiting { None } else { Some(false) },
                other_key: there.is_none() && other.is_some(),
                opened: mac.opened,
            }
        })
        .collect();

    let mut keys: Vec<KeyHash> = Vec::new();
    for key in places.iter().filter_map(answered) {
        if !known(key) && !keys.contains(&key) {
            keys.push(key);
        }
    }
    for key in keys {
        let at: Vec<&Place> = places.iter().filter(|place| answered(place) == Some(key)).collect();
        // A paired Mac's own address answering with this key is that Mac's row, said above.
        if at.iter().all(|place| paired.iter().any(|mac| same(&mac.address, &place.address))) {
            continue;
        }
        let Some(near) = nearest(at.iter().copied()) else {
            continue;
        };
        // Kept under its tailnet name where it has one, which finds it from any network.
        let kept = at.iter().find(|place| place.route == Route::Tailnet).unwrap_or(&near);
        list.push(Found {
            name: near.name.clone(),
            address: kept.address.clone(),
            dial: Some(near.dial.clone()),
            route: Some(near.route),
            key: Some(key.to_hex()),
            paired: false,
            sharing: Some(true),
            other_key: false,
            opened: None,
        });
    }
    list
}

// A name as `avahi-browse --parsable` writes it: `\032` for a byte by its number, `\.` for a character by itself.
fn unescaped(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut at = 0;
    while at < bytes.len() {
        let number = bytes.get(at + 1..at + 4).filter(|digits| bytes[at] == b'\\' && digits.iter().all(u8::is_ascii_digit));
        match number.and_then(|digits| std::str::from_utf8(digits).ok()?.parse::<u8>().ok()) {
            Some(byte) => {
                out.push(byte);
                at += 4;
            }
            None if bytes[at] == b'\\' && at + 1 < bytes.len() => {
                out.push(bytes[at + 1]);
                at += 2;
            }
            None => {
                out.push(bytes[at]);
                at += 1;
            }
        }
    }
    String::from_utf8_lossy(&out).chars().filter(|character| !character.is_control()).take(64).collect()
}

// What a Mac takes for a host to dial (`FoundMac.host`): letters, digits, dots and hyphens, 253 at most.
fn host(text: &str) -> Option<String> {
    let host = text.to_ascii_lowercase();
    let fits = |byte: u8| byte.is_ascii_lowercase() || byte.is_ascii_digit() || byte == b'.' || byte == b'-';
    (!host.is_empty() && host.len() <= 253 && host.bytes().all(fits)).then_some(host)
}

/// The Macs Avahi heard announce Echo's service, from what `avahi-browse --resolve --parsable` wrote: each under its
/// name, at the host its TXT record says to dial. One with no host to dial isn't listed, as on a Mac.
pub fn adverts(text: &str) -> Vec<Place> {
    let mut heard: Vec<(Place, bool)> = Vec::new();
    for line in text.lines() {
        let fields: Vec<&str> = line.splitn(10, ';').collect();
        let &["=", _, _, name, _, _, target, address, _, records] = fields.as_slice() else {
            continue;
        };
        let said = records.split('"').find_map(|record| {
            let (key, value) = record.split_once('=')?;
            key.eq_ignore_ascii_case("host").then_some(value)
        });
        let Some(host) = said.and_then(host) else {
            continue;
        };
        let name = unescaped(name);
        // Avahi already knows the number of the host it resolved: dialling that asks no resolver for a `.local` name.
        let number = address.parse::<std::net::Ipv4Addr>().ok().filter(|_| same(&host, target));
        let place = Place {
            name: if name.trim().is_empty() { host.clone() } else { name },
            dial: number.map(|number| number.to_string()).unwrap_or_else(|| host.clone()),
            address: host,
            route: Route::Network,
        };
        // Heard once on each interface and protocol: the first with a number is kept.
        match heard.iter().position(|(known, _)| known.name == place.name) {
            Some(at) if !heard[at].1 && number.is_some() => heard[at] = (place, true),
            Some(_) => {}
            None if heard.len() < HEARD_MOST => heard.push((place, number.is_some())),
            None => {}
        }
    }
    heard.into_iter().map(|(place, _)| place).collect()
}

// What this computer announces itself is left out, as it isn't opened from itself; a test's service is heard from
// here too.
async fn heard(test: Option<&str>) -> Vec<Place> {
    let mut asked = vec!["--resolve", "--parsable", "--terminate"];
    match test {
        Some(service) => asked.push(service),
        None => asked.extend(["--ignore-local", SERVICE]),
    }
    let mut browse = tokio::process::Command::new("avahi-browse");
    browse.args(asked).stderr(Stdio::null());
    adverts(&said_within(browse, HEAR_LIMIT).await)
}

// What a program writes before it ends, or before the time is up: it is ended then, and what it wrote still counts.
async fn said_within(mut program: tokio::process::Command, limit: Duration) -> String {
    let mut said = Vec::new();
    if let Ok(mut running) = program.stdin(Stdio::null()).stdout(Stdio::piped()).kill_on_drop(true).spawn()
        && let Some(mut out) = running.stdout.take()
    {
        let _ = tokio::time::timeout(limit, out.read_to_end(&mut said)).await;
    }
    String::from_utf8_lossy(&said).into_owned()
}

async fn on_tailnet() -> Vec<Place> {
    let macs = tokio::task::spawn_blocking(tailscale::discover_macs).await;
    let Ok(Ok(macs)) = macs else {
        return Vec::new();
    };
    macs.into_iter()
        .filter(|mac| mac.online)
        .map(|mac| Place {
            name: mac.name,
            dial: mac.tailscale_ip.unwrap_or_else(|| mac.dns_name.clone()),
            address: mac.dns_name,
            route: Route::Tailnet,
        })
        .collect()
}

/// Every place a Mac may answer at now: those heard on the local network, the tailnet's Macs, and each paired Mac's
/// own address where neither found it.
pub async fn places(paired: &[PairedMac], test: Option<&str>) -> Vec<Place> {
    let (mut places, tailnet) = tokio::join!(heard(test), on_tailnet());
    places.extend(tailnet);
    for mac in paired {
        if !places.iter().any(|place| same(&place.address, &mac.address)) {
            let route = if mac.address.to_ascii_lowercase().ends_with(LOCAL_SUFFIX) { Route::Network } else { Route::Tailnet };
            places.push(Place { name: mac.name.clone(), address: mac.address.clone(), dial: mac.address.clone(), route });
        }
    }
    places
}

// Whether Echo shares at a place, and with which key: a connection opened and closed, with nothing said.
async fn asked(dial: String, identity: Arc<Identity>) -> (String, Option<KeyHash>) {
    let number = match dial.parse::<IpAddr>() {
        Ok(number) => Some(number),
        Err(_) => match tokio::time::timeout(ASK_LIMIT, tokio::net::lookup_host((dial.as_str(), 0))).await {
            Ok(Ok(found)) => {
                let found: Vec<SocketAddr> = found.collect();
                found.iter().find(|address| address.is_ipv4()).or(found.first()).map(SocketAddr::ip)
            }
            _ => None,
        },
    };
    let Some(number) = number else {
        return (dial, None);
    };
    match EchoLink::connect(&number.to_string(), &identity, None, ASK_LIMIT).await {
        Ok((_, connection, key)) => {
            connection.close(0u32.into(), b"");
            (dial, Some(key))
        }
        Err(_) => (dial, None),
    }
}

/// Looks for Macs, and says the list each time an answer changes it; the last one said is the one returned. A test
/// names a Bonjour service of its own in `ECHO_FIND_SERVICE`, as it names its port in `ECHO_DIAL_PORT`.
pub async fn look(tell: impl FnMut(&[Found])) -> Result<Vec<Found>> {
    look_but(&[], tell).await
}

/// The same look, past the places named by their address or by what is dialled there: a computer that is open in a
/// window is not asked whether it shares.
pub async fn look_but(skip: &[String], mut tell: impl FnMut(&[Found])) -> Result<Vec<Found>> {
    let test = std::env::var("ECHO_FIND_SERVICE").ok();
    let identity = Arc::new(Identity::load_or_create()?);
    let mut paired: Vec<PairedMac> = PairedStore::load()?.macs.into_values().collect();
    paired.sort_by_key(|mac| mac.name.to_lowercase());
    let mut answers = Answers::new();
    let mut list = listed(&paired, &[], &answers);
    // The paired Macs show at once, before anything is asked of the network: where each is isn't known yet, which is
    // not the same as away.
    for found in &mut list {
        found.sharing = None;
    }
    tell(&list);

    let mut places = places(&paired, test.as_deref()).await;
    places.retain(|place| !skip.iter().any(|skipped| same(&place.address, skipped) || place.dial == *skipped));
    let mut asking = JoinSet::new();
    let mut dialled: Vec<&str> = Vec::new();
    for place in &places {
        if !dialled.contains(&place.dial.as_str()) {
            dialled.push(&place.dial);
            asking.spawn(asked(place.dial.clone(), identity.clone()));
        }
    }
    let mut said = false;
    while let Some(answer) = asking.join_next().await {
        if let Ok((dial, key)) = answer {
            answers.insert(dial, key);
        }
        let now = listed(&paired, &places, &answers);
        if now != list || !said {
            list = now;
            tell(&list);
            said = true;
        }
    }
    if !said {
        list = listed(&paired, &places, &answers);
        tell(&list);
    }
    // Each place hears that this left, and doesn't hold a connection open until it times out.
    tokio::time::sleep(Duration::from_millis(100)).await;
    Ok(list)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn key(byte: u8) -> KeyHash {
        KeyHash([byte; 32])
    }

    fn place(name: &str, address: &str, dial: &str, route: Route) -> Place {
        Place { name: name.to_owned(), address: address.to_owned(), dial: dial.to_owned(), route }
    }

    fn mac(name: &str, address: &str, key: KeyHash) -> PairedMac {
        PairedMac { name: name.to_owned(), address: address.to_owned(), key_hash: key.to_hex(), opened: None, renamed: false }
    }

    fn answers(said: &[(&str, Option<KeyHash>)]) -> Answers {
        said.iter().map(|(dial, key)| ((*dial).to_owned(), *key)).collect()
    }

    // One Mac with three nodes on the tailnet, of which one answers, and its advert on the local network.
    fn one_mac_at_four_places() -> Vec<Place> {
        vec![
            place("Ada’s MacBook Pro", "adas-macbook-pro.local", "192.168.1.20", Route::Network),
            place("adas-macbook-pro", "adas-macbook-pro.tail.ts.net", "100.64.0.3", Route::Tailnet),
            place("adas-macbook-pro-1", "adas-macbook-pro-1.tail.ts.net", "100.64.0.4", Route::Tailnet),
            place("adas-macbook-pro-2", "adas-macbook-pro-2.tail.ts.net", "100.64.0.7", Route::Tailnet),
        ]
    }

    #[test]
    fn a_mac_found_at_many_places_is_one_row_where_it_answered() {
        let places = one_mac_at_four_places();
        let said = answers(&[
            ("192.168.1.20", Some(key(1))),
            ("100.64.0.3", None),
            ("100.64.0.4", Some(key(1))),
            ("100.64.0.7", None),
        ]);
        let list = listed(&[], &places, &said);
        assert_eq!(list.len(), 1);
        assert_eq!(list[0].name, "Ada’s MacBook Pro");
        assert_eq!(list[0].dial.as_deref(), Some("192.168.1.20"));
        assert_eq!(list[0].route, Some(Route::Network));
        assert_eq!(list[0].address, "adas-macbook-pro-1.tail.ts.net");
        assert!(!list[0].paired);
        assert_eq!(list[0].sharing, Some(true));
    }

    #[test]
    fn a_place_nothing_answers_at_is_no_row() {
        let places = one_mac_at_four_places();
        assert!(listed(&[], &places, &Answers::new()).is_empty());
        let nobody = answers(&[("192.168.1.20", None), ("100.64.0.3", None), ("100.64.0.4", None), ("100.64.0.7", None)]);
        assert!(listed(&[], &places, &nobody).is_empty());
    }

    #[test]
    fn a_paired_mac_is_listed_always_and_opened_where_its_key_answers() {
        let paired = [mac("Studio", "adas-macbook-pro-1.tail.ts.net", key(1))];
        let places = one_mac_at_four_places();

        let waiting = listed(&paired, &places, &answers(&[("100.64.0.3", None)]));
        assert_eq!(waiting.len(), 1);
        assert_eq!((waiting[0].sharing, waiting[0].dial.as_deref()), (None, None));

        let away = answers(&[("192.168.1.20", None), ("100.64.0.3", None), ("100.64.0.4", None), ("100.64.0.7", None)]);
        let away = listed(&paired, &places, &away);
        assert_eq!((away[0].sharing, away[0].dial.as_deref()), (Some(false), None));

        let tailnet_only = answers(&[("192.168.1.20", None), ("100.64.0.3", None), ("100.64.0.4", Some(key(1))), ("100.64.0.7", None)]);
        let there = listed(&paired, &places, &tailnet_only);
        assert_eq!(there.len(), 1);
        assert_eq!(there[0].name, "Studio");
        assert_eq!(there[0].address, "adas-macbook-pro-1.tail.ts.net");
        assert_eq!(there[0].dial.as_deref(), Some("100.64.0.4"));
        assert_eq!(there[0].route, Some(Route::Tailnet));
        assert!(there[0].paired && !there[0].other_key);

        let both = answers(&[("192.168.1.20", Some(key(1))), ("100.64.0.4", Some(key(1)))]);
        let near = listed(&paired, &places, &both);
        assert_eq!(near.len(), 1);
        assert_eq!(near[0].dial.as_deref(), Some("192.168.1.20"));
    }

    #[test]
    fn a_paired_macs_address_answering_with_another_key_says_so() {
        let paired = [mac("Studio", "studio.local", key(1))];
        let places = [place("Studio", "studio.local", "studio.local", Route::Network)];
        let list = listed(&paired, &places, &answers(&[("studio.local", Some(key(9)))]));
        assert_eq!(list.len(), 1);
        assert!(list[0].other_key);
        assert_eq!(list[0].key.as_deref(), Some(key(1).to_hex().as_str()));
        assert_eq!(list[0].dial.as_deref(), Some("studio.local"));
    }

    #[test]
    fn two_macs_are_two_rows_paired_first() {
        let paired = [mac("Studio", "studio.tail.ts.net", key(1))];
        let places = [
            place("mini", "mini.tail.ts.net", "100.64.0.2", Route::Tailnet),
            place("studio", "studio.tail.ts.net", "100.64.0.1", Route::Tailnet),
        ];
        let list = listed(&paired, &places, &answers(&[("100.64.0.2", Some(key(2))), ("100.64.0.1", Some(key(1)))]));
        assert_eq!(list.iter().map(|mac| mac.name.as_str()).collect::<Vec<_>>(), ["Studio", "mini"]);
        assert_eq!(list[1].address, "mini.tail.ts.net");
    }

    #[tokio::test]
    async fn one_that_never_answers_hides_no_other() {
        let mut program = tokio::process::Command::new("sh");
        program.args(["-c", "echo heard; exec sleep 5"]);
        assert_eq!(said_within(program, Duration::from_millis(500)).await, "heard\n");
    }

    #[test]
    fn adverts_are_read_as_avahi_writes_them() {
        let text = "+;wlan0;IPv4;Ada\\226\\128\\153s\\032MacBook\\032Pro;_echo-mac._udp;local\n\
            =;wlan0;IPv6;Ada\\226\\128\\153s\\032MacBook\\032Pro;_echo-mac._udp;local;Adas-MacBook-Pro.local;fe80::1;7678;\"host=Adas-MacBook-Pro.local\"\n\
            =;wlan0;IPv4;Ada\\226\\128\\153s\\032MacBook\\032Pro;_echo-mac._udp;local;Adas-MacBook-Pro.local;192.168.1.20;7678;\"host=Adas-MacBook-Pro.local\"\n\
            =;wlan0;IPv4;Omarchy\\.\\059;_echo-mac._udp;local;omarchy.local;192.168.1.21;7678;\"other=1\" \"host=omarchy.example.ts.net\"\n\
            =;wlan0;IPv4;No\\032host;_echo-mac._udp;local;nohost.local;192.168.1.9;7678;\"else=1\"\n\
            =;wlan0;IPv4;Bad\\032host;_echo-mac._udp;local;bad.local;192.168.1.9;7678;\"host=bad host\"\n";
        let heard = adverts(text);
        assert_eq!(
            heard,
            [
                place("Ada’s MacBook Pro", "adas-macbook-pro.local", "192.168.1.20", Route::Network),
                // The host its record names isn't the one Avahi resolved, so the name is dialled.
                place("Omarchy.;", "omarchy.example.ts.net", "omarchy.example.ts.net", Route::Network),
            ]
        );
    }
}
