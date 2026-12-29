//! What another program says, for one that may never finish.

use std::io::{ErrorKind, Read};
use std::os::fd::AsRawFd;
use std::os::unix::process::CommandExt;
use std::process::{ChildStdout, Command, Stdio};
use std::time::{Duration, Instant};

/// Why there is nothing whole from a program.
#[derive(Debug, PartialEq, Eq)]
pub enum Short {
    /// It wrote more than was asked for: this is as much of it as was.
    TooMuch(Vec<u8>),
    /// It isn't there, failed, or wasn't done in time.
    Failed,
}

/// What `program` writes, at most `most` bytes of it, read within `limit`; then it waits for the program to end.
pub fn output(program: &str, arguments: &[&str], most: usize, limit: Duration) -> Result<Vec<u8>, Short> {
    let mut child = Command::new(program)
        .args(arguments)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .process_group(0)
        .spawn()
        .map_err(|_| Short::Failed)?;
    let ends = Instant::now() + limit;
    let said = child.stdout.take().ok_or(Short::Failed).and_then(|out| read(out, most, ends));
    if said.is_err() {
        // With what it started: `wl-paste` leaves the reading to a `cat`, which would wait for as long as the program
        // that is stuck.
        unsafe { libc::kill(-(child.id() as i32), libc::SIGKILL) };
    }
    let ended = child.wait().map_err(|_| Short::Failed)?;
    said.and_then(|said| if ended.success() { Ok(said) } else { Err(Short::Failed) })
}

/// All a program writes before it closes its output, as `output` reads it.
pub fn read(mut out: ChildStdout, most: usize, ends: Instant) -> Result<Vec<u8>, Short> {
    let (mut said, mut part) = (Vec::new(), [0; 8192]);
    loop {
        let left = ends.saturating_duration_since(Instant::now()).as_millis() as i32;
        let mut ready = libc::pollfd { fd: out.as_raw_fd(), events: libc::POLLIN, revents: 0 };
        match unsafe { libc::poll(&mut ready, 1, left) } {
            0 => return Err(Short::Failed),
            -1 if std::io::Error::last_os_error().kind() == ErrorKind::Interrupted => continue,
            -1 => return Err(Short::Failed),
            _ => {}
        }
        match out.read(&mut part).map_err(|_| Short::Failed)? {
            0 => return Ok(said),
            count => said.extend_from_slice(&part[..count]),
        }
        if said.len() > most {
            said.truncate(most);
            return Err(Short::TooMuch(said));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const LONG: Duration = Duration::from_secs(20);

    #[test]
    fn a_program_that_never_finishes_is_given_up() {
        assert_eq!(output("sleep", &["60"], 10, Duration::from_millis(50)), Err(Short::Failed));
        let begun = ["-c", "echo so far; exec sleep 60"];
        assert_eq!(output("sh", &begun, 100, Duration::from_millis(200)), Err(Short::Failed));
    }

    #[test]
    fn what_is_too_long_or_failed_says_which() {
        assert_eq!(output("printf", &["12345"], 5, LONG), Ok(b"12345".to_vec()));
        assert_eq!(output("printf", &["123456"], 5, LONG), Err(Short::TooMuch(b"12345".to_vec())));
        assert_eq!(output("sh", &["-c", "echo half; exit 1"], 100, LONG), Err(Short::Failed));
    }
}
