import CoreGraphics
import EchoFront
import EchoWire

/// The Mac trackpad's system swipes as fingers make them on the glass, or on a trackpad with a key held: three fingers
/// sideways for the next desktop, up for Mission Control and down for the front app's windows, and two fingers in from
/// the right edge for Notification Center. Each swipe sends one action, once its main direction is decided: the axis
/// whose travel first reaches ``reach`` while it is at least twice the other's. A swipe that ends first, or stays
/// diagonal, sends nothing.
///
/// It remembers what the last of its own actions left open, Mission Control or the app's windows, from what the stage
/// sends: a swipe the other way then sends the same action again, which closes it there, and one the same way sends
/// nothing, as it is open already, as on the Mac. A move of the pointer keeps it, as moving the pointer in Mission
/// Control doesn't close it, and so do a desktop's and a modifier key's, which Mission Control stays open across, as
/// the key that swipes on a trackpad goes down and up between swipes; anything else the stage sends forgets it. Pure.
nonisolated struct SystemSwipe {
  /// Which fingers make the swipe.
  enum Fingers {
    /// Three fingers anywhere on the picture.
    case three
    /// Two fingers that landed near the picture's right edge, which only swipe left.
    case twoFromRightEdge
    /// Two fingers on a trackpad with the key chosen for it held (``TrackpadScroll``), which swipe as three on the
    /// glass.
    case trackpadWithKey
  }

  /// How far the fingers' middle travels on one axis, in points, before the swipe's direction is decided: a sixth of a
  /// phone's width, where three fingers span about 100. Unmeasured. On a trackpad, in its scroll's points: an iPad
  /// Air's Magic Keyboard gave 56 to 251 for each stroke of an ordinary scroll.
  private static let reach: CGFloat = 60
  /// How many times the other axis's travel the main one must be.
  private static let lead: CGFloat = 2

  private var fingers: Fingers?
  private var open: SystemAction?

  /// The fingers' pan began.
  ///
  /// - Parameter fingers: Which fingers make it.
  mutating func began(_ fingers: Fingers) {
    self.fingers = fingers
  }

  /// The fingers moved: the action to send, once and only once a swipe, as its direction is decided.
  ///
  /// - Parameter travel: The middle's travel since the last of its fingers landed, in the window's points, so neither
  ///   the picture's zoom nor its scrolling changes it.
  /// - Returns: The action, at most once a swipe.
  mutating func moved(by travel: CGPoint) -> SystemAction? {
    guard let fingers else {
      return nil
    }
    let across = abs(travel.x)
    let down = abs(travel.y)
    let sideways = across >= Self.reach && across >= Self.lead * down
    let upOrDown = down >= Self.reach && down >= Self.lead * across
    guard sideways || upOrDown else {
      return nil
    }
    self.fingers = nil
    switch (fingers, sideways) {
    case (.twoFromRightEdge, true): return travel.x < 0 ? .notificationCenter : nil
    case (.twoFromRightEdge, false): return nil
    case (.three, true), (.trackpadWithKey, true): return travel.x < 0 ? .desktopRight : .desktopLeft
    case (.three, false), (.trackpadWithKey, false):
      return travel.y < 0 ? swiped(opening: .missionControl) : swiped(opening: .appWindows)
    }
  }

  /// The fingers lifted, or the pan was cancelled, as by a fourth finger: nothing more is sent for it.
  mutating func ended() {
    fingers = nil
  }

  /// The stage sent a message: what it does on the Mac to Mission Control and the app's windows, as far as this swipe
  /// can tell, is kept. Every message the stage sends comes here, this swipe's own actions among them.
  mutating func sent(_ message: InputMessage) {
    switch message {
    case .pointer:
      break
    case .key(let key) where KeyCode.isModifier(key.code):
      break
    case .systemAction(let request):
      switch request.action {
      case .missionControl, .appWindows:
        open = open == request.action ? nil : request.action
      case .desktopRight, .desktopLeft:
        break
      case .showDesktop, .apps, .notificationCenter, .lookUp:
        forget()
      }
    case .frameAck, .key, .click, .scroll, .letGo, .draggedOut, .clipboard, .paste, .text, .unlock, .open:
      forget()
    }
  }

  // What a swipe left open is closed now, as something else went there.
  private mutating func forget() {
    open = nil
  }

  // A swipe up opens Mission Control and down the app's windows, unless one is open: the other way closes it with its
  // own action, and the same way leaves it open.
  private func swiped(opening action: SystemAction) -> SystemAction? {
    guard let open else {
      return action
    }
    return open == action ? nil : open
  }
}
