import AppKit
import EchoLink

/// A click that went to another app, as each on the menu bar's glyph does on macOS 27: the guard that drops what Echo
/// posts for a viewer (``PostedInputGuard``) never sees it, and the click Echo gets for it is one AppKit makes, which
/// says nothing of whose it was. So the last such click says whose the press is, wherever it was, as the glyph stands
/// in every display's menu bar.
nonisolated struct GlyphClick: Equatable, Sendable {
  /// What a press on the glyph does.
  enum Answer: Equatable, Sendable {
    case open
    case close
    /// A viewer pressed it: nothing opens, and the note says why by the place clicked, as Quartz gives it.
    case refuse(CGPoint)
  }

  // How long after a click a press still comes of it: well past what macOS takes to tell Echo, and short of the person
  // pressing the glyph next with no click at all, as VoiceOver does.
  private static let fresh: TimeInterval = 1

  private let isPosted: Bool
  private let place: CGPoint
  private let time: TimeInterval

  /// Reads a click that went to another app.
  ///
  /// - Parameters:
  ///   - event: The click.
  ///   - time: The time now: an event a program makes carries none of its own.
  init?(_ event: NSEvent, at time: TimeInterval) {
    guard let quartz = event.cgEvent else {
      return nil
    }
    isPosted = quartz.getIntegerValueField(.eventSourceUserData) == InputTag.value
    place = quartz.location
    self.time = time
  }

  /// What a press on the glyph does: a viewer's opens nothing, though it closes the panel, as its click anywhere does.
  ///
  /// - Parameters:
  ///   - isOpen: Whether the panel is open.
  ///   - last: The last click that went to another app.
  ///   - now: The time now, on the same clock as the click's.
  /// - Returns: What to do.
  static func answer(isOpen: Bool, last: GlyphClick?, at now: TimeInterval) -> Answer {
    guard !isOpen else {
      return .close
    }
    guard let last, last.isPosted, now - last.time <= fresh else {
      return .open
    }
    return .refuse(last.place)
  }
}
