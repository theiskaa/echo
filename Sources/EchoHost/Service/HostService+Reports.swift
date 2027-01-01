import EchoLink
import EchoWire

extension HostService {
  func clearViewer() {
    state.viewer = nil
    state.viewerDevice = nil
    state.viewerKey = nil
    state.viewerMayControl = false
    state.askingToHear = nil
    state.viewerHears = false
    state.pictureBlocked = false
    state.controlBlocked = false
    state.lock = .unlocked
    state.transferred = nil
  }

  // How this Mac's screen stands, for as long as the session runs.
  func follow(_ locks: AsyncStream<ScreenLock>, _ number: Int) async {
    for await lock in locks {
      guard current?.number == number, state.viewer != nil else {
        return
      }
      state.lock = lock
    }
  }

  // Files went one way or the other in the session running: the banner names them.
  func transferred(_ name: String, _ count: Int, _ way: Transferred.Way, _ number: Int) {
    guard current?.number == number, state.viewer != nil else {
      return
    }
    let next = (state.transferred?.number ?? 0) + 1
    state.transferred = Transferred(name: name, count: count, way: way, number: next)
  }

  // What the session running told its viewer this Mac can't give, so the person here hears it too; a session already
  // replaced, or ended here and only saying goodbye, says nothing.
  func noted(_ notice: Notice, _ number: Int) {
    guard current?.number == number, state.viewer != nil else {
      return
    }
    switch notice {
    case .screenRecordingOff:
      state.pictureBlocked = true
    case .accessibilityOff:
      state.controlBlocked = true
    case .controlBack, .watchOnly:
      state.controlBlocked = false
    case .ended:
      stopSession()
    case .locked, .unlocked, .pictureFailed, .clipboardNotAllowed, .filesUnreadable:
      break
    }
  }
}
