//! What another program says, for one that may never finish.

use std::io::{ErrorKind, Read};
use std::os::fd::AsRawFd;
use std::os::unix::process::CommandExt;
use std::process::{ChildStdout, Command, Stdio};
use std::time::{Duration, Instant};

/// What `program` writes, at most `most` bytes of it; none when it fails, writes more, or isn't done within `limit`.
pub fn output(program: &str, arguments: &[&str], most: usize, limit: Duration) -> Option<Vec<u8>> {
    let mut child = Command::new(program)
        .args(arguments)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .process_group(0)
        .spawn()
        .ok()?;
    let ends = Instant::now() + limit;
    let said = child.stdout.take().and_then(|out| read(out, most, ends));
    if said.is_none() {
        // With what it started: `wl-paste` leaves the reading to a `cat`, which would wait for as long as the program
        // that is stuck.
        unsafe { libc::kill(-(child.id() as i32), libc::SIGKILL) };
    }
    let ended = child.wait().ok()?;
    said.filter(|_| ended.success())
}

fn read(mut out: ChildStdout, most: usize, ends: Instant) -> Option<Vec<u8>> {
    let (mut said, mut part) = (Vec::new(), [0; 8192]);
    loop {
        let left = ends.saturating_duration_since(Instant::now()).as_millis() as i32;
        let mut ready = libc::pollfd { fd: out.as_raw_fd(), events: libc::POLLIN, revents: 0 };
        match unsafe { libc::poll(&mut ready, 1, left) } {
            0 => return None,
            -1 if std::io::Error::last_os_error().kind() == ErrorKind::Interrupted => continue,
            -1 => return None,
            _ => {}
        }
        match out.read(&mut part).ok()? {
            0 => return Some(said),
            count => said.extend_from_slice(&part[..count]),
        }
        if said.len() > most {
            return None;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const LONG: Duration = Duration::from_secs(20);

    #[test]
    fn a_program_that_never_finishes_is_given_up() {
        assert_eq!(output("sleep", &["60"], 10, Duration::from_millis(50)), None);
        assert_eq!(output("sh", &["-c", "echo so far; exec sleep 60"], 100, Duration::from_millis(200)), None);
    }

    #[test]
    fn what_is_too_long_or_failed_is_nothing() {
        assert_eq!(output("printf", &["12345"], 5, LONG), Some(b"12345".to_vec()));
        assert_eq!(output("printf", &["123456"], 5, LONG), None);
        assert_eq!(output("sh", &["-c", "echo half; exit 1"], 100, LONG), None);
    }
}
