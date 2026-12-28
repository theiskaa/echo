//! How Echo on a Mac finds this computer on the local network: Echo's Bonjour service under this computer's name,
//! with the host to dial in its TXT record, as a sharing Mac announces itself (`Sources/EchoLink/Finding/Advert.swift`
//! and `Sources/EchoLink/Transport/LinkListener.swift`). Avahi does the announcing, for as long as the helper kept
//! running here lives. A Mac has no field to type an address in, so this is its one way to a computer that isn't a
//! Mac on its tailnet.

use crate::host::host_to_dial;
use std::process::Stdio;
use std::time::Duration;
use tokio::process::{Child, Command};
use tokio::sync::oneshot;
use tokio::task::JoinHandle;
use tracing::{info, warn};

/// Echo's Bonjour service type.
pub const SERVICE: &str = "_echo-mac._udp";
const HELPER: &str = "avahi-publish-service";
// How often the host to dial is looked at again: Tailscale comes up and goes while this computer is shared.
const LOOK_EVERY: Duration = Duration::from_secs(15);
// How long the helper is given to leave when told to, which is when Avahi says this computer is gone.
const LEAVE_LIMIT: Duration = Duration::from_secs(2);
// A Bonjour name's most bytes.
const NAME_MOST: usize = 63;

/// This computer's announcement, until it is stopped.
pub struct Announce {
    stop: oneshot::Sender<()>,
    kept: JoinHandle<()>,
}

impl Announce {
    /// Announces this computer under `name` as `service`, at `port`, from now on.
    pub fn start(name: &str, service: &str, port: u16) -> Self {
        let (stop, stopped) = oneshot::channel();
        let kept = tokio::spawn(keep(fitted(name), service.to_owned(), port, stopped));
        Self { stop, kept }
    }

    /// Takes the announcement back, so no Mac lists a computer that shares no more.
    pub async fn stop(self) {
        let _ = self.stop.send(());
        let _ = self.kept.await;
    }
}

// The name cut to what Bonjour carries, between characters.
fn fitted(name: &str) -> String {
    let mut end = name.len().min(NAME_MOST);
    while !name.is_char_boundary(end) {
        end -= 1;
    }
    name[..end].to_owned()
}

// What a Mac takes for a host to dial (`FoundMac.host`): letters, digits, dots and hyphens, 253 at most.
fn dialled(host: &str) -> Option<String> {
    let host = host.trim_end_matches('.').to_ascii_lowercase();
    let fits = |byte: u8| byte.is_ascii_lowercase() || byte.is_ascii_digit() || byte == b'.' || byte == b'-';
    (!host.is_empty() && host.len() <= 253 && host.bytes().all(fits)).then_some(host)
}

async fn keep(name: String, service: String, port: u16, mut stopped: oneshot::Receiver<()>) {
    let mut helper: Option<(Child, String)> = None;
    // Said once, not at every look.
    let mut missing = false;
    loop {
        let host = host_to_dial().await.as_deref().and_then(dialled);
        let running = match helper.as_mut() {
            Some((child, _)) => matches!(child.try_wait(), Ok(None)),
            None => false,
        };
        if !running || helper.as_ref().map(|(_, announced)| announced) != host.as_ref() {
            if let Some((child, _)) = helper.take() {
                leave(child).await;
            }
            match host {
                Some(host) => match announce(&name, &service, port, &host) {
                    Ok(child) => {
                        info!("Announced on the local network as \"{name}\", to dial at {host}");
                        helper = Some((child, host));
                        missing = false;
                    }
                    Err(error) if !missing => {
                        warn!("Echo on a Mac won't find this computer by itself: {HELPER} didn't start ({error})");
                        missing = true;
                    }
                    Err(_) => {}
                },
                None if !missing => {
                    warn!("Echo on a Mac won't find this computer by itself: neither Tailscale nor Avahi names it");
                    missing = true;
                }
                None => {}
            }
        }
        tokio::select! {
            _ = &mut stopped => break,
            _ = tokio::time::sleep(LOOK_EVERY) => {}
        }
    }
    if let Some((child, _)) = helper.take() {
        leave(child).await;
    }
}

fn announce(name: &str, service: &str, port: u16, host: &str) -> std::io::Result<Child> {
    let mut command = Command::new(HELPER);
    // It waits for Avahi when Avahi isn't up yet, and what follows `--` is never read as an option, whatever the
    // name is.
    command
        .args(["--no-fail", "--service", "--", name, service, &port.to_string(), &format!("host={host}")])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .kill_on_drop(true);
    // However this program ends, the helper ends with it: an announcement left behind would name a computer that
    // shares no more.
    unsafe {
        command.pre_exec(|| {
            if libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM) != 0 {
                return Err(std::io::Error::last_os_error());
            }
            Ok(())
        });
    }
    command.spawn()
}

// Asked to leave, so Avahi says goodbye for it; ended if it doesn't.
async fn leave(mut child: Child) {
    if let Some(pid) = child.id() {
        unsafe { libc::kill(pid as libc::pid_t, libc::SIGTERM) };
    }
    if tokio::time::timeout(LEAVE_LIMIT, child.wait()).await.is_err() {
        let _ = child.kill().await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_name_is_cut_between_characters() {
        assert_eq!(fitted("Omarchy"), "Omarchy");
        let long = "é".repeat(40);
        let cut = fitted(&long);
        assert_eq!(cut.len(), 62);
        assert!(long.starts_with(&cut));
    }

    #[test]
    fn only_a_host_a_mac_would_dial_is_announced() {
        assert_eq!(dialled("Omarchy.example.ts.net.").as_deref(), Some("omarchy.example.ts.net"));
        assert_eq!(dialled("100.64.0.9").as_deref(), Some("100.64.0.9"));
        assert_eq!(dialled("fd7a:115c:a1e0::1"), None);
        assert_eq!(dialled("my_host.local"), None);
        assert_eq!(dialled(""), None);
    }
}
