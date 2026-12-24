import AppKit
import EchoLink

/// Drops files at a point on this Mac as a person's drag would: a tiny panel of Echo's own under the point, a left
/// press posted into it that starts a drag of the files, the panel moved aside, a few drags posted around the point and
/// back, and the release there. Whatever is under the point takes them, or doesn't, as it would a person's drop.
///
/// Measured on macOS 27 (`files-drop-spike.md`): a drag started this way from a non-activating panel is carried by
/// posted events, and its end tells a drop taken (copy) from one refused (none), 20 times of 20. Nothing here waits
/// longer than the guard's opening: no drag begun, or no end, in time is a drop not taken. A class, as AppKit's drag
/// tells it the drag began and ended through its view's callbacks.
@MainActor
final class PostedDrop {
  // The panel's side, in points: under the point and nothing more.
  private static let side: CGFloat = 3
  // How long the press has to start the drag: the spike's began at once.
  private static let toBegin = Duration.milliseconds(250)
  // The drags around the point, in points, and the time between them: slower than a hand, so each is seen. The
  // spike's own pacing, which worked, ended every drop within 640 ms; this one takes about 300 ms before the release.
  private static let path: [CGVector] = [
    CGVector(dx: 6, dy: 0), CGVector(dx: 6, dy: 6), CGVector(dx: 0, dy: 6), CGVector(dx: 2, dy: 2), .zero,
  ]
  private static let step = Duration.milliseconds(30)
  // Held over the place before the release, so it sees the drag enter and update.
  private static let hover = Duration.milliseconds(120)
  // How often the drag's state is looked at while waiting, only while a drop runs.
  private static let look = Duration.milliseconds(10)
  // How long the panel has to show at the point: ordered in, it reaches the window server's list a moment later, and a
  // press posted before then goes to the window under it, as it did on macOS 26.2 every time, where the drag never
  // began. The spike that worked waited 300 ms.
  private static let toShow = Duration.milliseconds(300)

  private let opening: DropOpening
  private let hidden: HiddenWindows
  private let pause: @Sendable (Duration) async throws -> Void
  private let elapsed: @Sendable () -> Duration
  private var began = false
  private var operation: NSDragOperation?

  /// Creates the dropper.
  ///
  /// - Parameters:
  ///   - opening: The guard's opening, which lets the drop's own posted events reach its panel.
  ///   - hidden: Where the panel is left out of the picture.
  ///   - pause: Waits between the drop's steps and looks; the clock's sleep outside tests.
  ///   - elapsed: The time since some fixed moment, which the drop's limits are told by.
  init(
    opening: DropOpening,
    hidden: HiddenWindows,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    elapsed: @escaping @Sendable () -> Duration
  ) {
    self.opening = opening
    self.hidden = hidden
    self.pause = pause
    self.elapsed = elapsed
  }

  /// Drops files at a point.
  ///
  /// - Parameters:
  ///   - files: The files.
  ///   - point: In global points from the top left.
  ///   - goes: Whether the drop still goes, asked once its panel shows, just before the press is posted, and again
  ///     before each drag and the release.
  /// - Returns: Whether its press was posted there, and whether the place there took them.
  func drop(_ files: [URL], at point: CGPoint, while goes: @Sendable () -> Bool) async -> DropOutcome {
    guard CGPreflightPostEventAccess(), let source = CGEventSource(stateID: .privateState) else {
      Log.files.notice("The drop wasn't posted: Echo may not post events here")
      return .notPosted
    }
    began = false
    operation = nil
    let panel = Self.panel()
    let window = panel.windowNumber
    panel.contentView = DropSource(
      files: files,
      began: { [weak self] in
        self?.began = true
        // The press did its one thing: no other gets in.
        self?.opening.pressed(window: window)
      },
      ended: { [weak self] in self?.operation = $0 }
    )
    let area = CGRect(x: point.x - Self.side / 2, y: point.y - Self.side / 2, width: Self.side, height: Self.side)
    hidden.hide(window)
    panel.setFrame(Self.cocoa(area), display: true)
    panel.orderFrontRegardless()
    defer {
      opening.close(window: window)
      panel.orderOut(nil)
      // Only once it is off screen, so no frame of it goes out.
      hidden.unhide(window)
    }
    let ordered = elapsed()
    await wait(until: ordered + Self.toShow) {
      FrontWindow.at(point, in: ScreenWindows.listed())?.number == UInt32(window)
    }
    guard FrontWindow.at(point, in: ScreenWindows.listed())?.number == UInt32(window) else {
      Log.files.notice("The drop's panel wasn't at the point in \(self.since(ordered), privacy: .public)")
      return .notPosted
    }
    // Cut while the panel came, as the session ended or the screen locked: no press goes after that.
    guard goes() else {
      Log.files.notice("The drop wasn't posted: it was cut as its panel came")
      return .notPosted
    }
    let start = elapsed()
    let deadline = start + .nanoseconds(Int64(DropOpening.longest))
    opening.open(area, window: window)
    // A press that couldn't be made posted nothing, and left the pointer where it was.
    guard Self.post(.leftMouseDown, at: point, source) else {
      Log.files.notice("The drop wasn't posted: its press couldn't be made")
      return DropOutcome(pressed: false, taken: nil)
    }
    await wait(until: start + Self.toBegin) { self.began }
    opening.pressed(window: window)
    guard began else {
      Self.post(.leftMouseUp, at: point, source)
      Log.files.notice("The drop's drag didn't begin in \(self.since(start), privacy: .public)")
      return DropOutcome(pressed: true, taken: nil)
    }
    // Out from under the point, so the place there gets the drop, not the panel.
    panel.setFrameOrigin(Self.aside(from: point))
    for offset in Self.path {
      try? await pause(Self.step)
      guard goes() else {
        return await cutShort(panel, at: area, source, since: start)
      }
      Self.post(.leftMouseDragged, at: CGPoint(x: point.x + offset.dx, y: point.y + offset.dy), source)
    }
    try? await pause(Self.hover)
    guard goes() else {
      return await cutShort(panel, at: area, source, since: start)
    }
    Self.post(.leftMouseUp, at: point, source)
    await wait(until: deadline) { self.operation != nil }
    let ended = operation.map { "ended taking \($0.rawValue)" } ?? "had no end"
    Log.files.notice("The drop's drag \(ended, privacy: .public) after \(self.since(start), privacy: .public)")
    return DropOutcome(pressed: true, taken: operation.map { !$0.isEmpty })
  }

  // A drag cut once its press went, as the session ended or the screen locked, is let go over its own panel, brought
  // back under the point, which takes nothing: the press is balanced, and the place there gets no drop. Released at
  // once if the panel isn't there in time, as a press is never left held.
  private func cutShort(_ panel: NSPanel, at area: CGRect, _ source: CGEventSource, since start: Duration) async
    -> DropOutcome
  {
    let point = CGPoint(x: area.midX, y: area.midY)
    panel.setFrame(Self.cocoa(area), display: true)
    let back = elapsed()
    await wait(until: back + Self.toShow) {
      FrontWindow.at(point, in: ScreenWindows.listed())?.number == UInt32(panel.windowNumber)
    }
    Self.post(.leftMouseUp, at: point, source)
    await wait(until: elapsed() + Self.toBegin) { self.operation != nil }
    let ended = operation.map { "ended taking \($0.rawValue)" } ?? "had no end"
    Log.files.notice(
      "The drop's drag was cut and \(ended, privacy: .public) after \(self.since(start), privacy: .public)"
    )
    return DropOutcome(pressed: true, taken: operation.map { !$0.isEmpty })
  }

  // How long since the press, in whole milliseconds, for the log.
  private func since(_ start: Duration) -> String {
    let taken = elapsed() - start
    return "\(taken.components.seconds * 1000 + taken.components.attoseconds / 1_000_000_000_000_000) ms"
  }

  // A cancelled task's sleep returns at once, so the wait ends rather than spinning on the main actor.
  private func wait(until deadline: Duration, _ done: () -> Bool) async {
    while !done(), !Task.isCancelled, elapsed() < deadline {
      try? await pause(Self.look)
    }
  }

  static func panel() -> NSPanel {
    let panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: side, height: side),
      styleMask: [.nonactivatingPanel, .borderless],
      backing: .buffered,
      defer: false
    )
    panel.level = .popUpMenu
    panel.isFloatingPanel = true
    panel.hidesOnDeactivate = false
    // Ordered in while Echo is hidden, a panel that hides brings Echo's windows back, maybe over the place dropped on.
    panel.canHide = false
    panel.becomesKeyOnlyIfNeeded = true
    panel.isReleasedWhenClosed = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    return panel
  }

  // Each event carries Echo's tag, so the guard knows it as Echo's and lets only the drop's own through. Whether it
  // was made and posted.
  @discardableResult
  private static func post(_ type: CGEventType, at point: CGPoint, _ source: CGEventSource) -> Bool {
    guard
      let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: .left)
    else {
      return false
    }
    event.setIntegerValueField(.eventSourceUserData, value: InputTag.value)
    event.post(tap: .cgSessionEventTap)
    return true
  }

  // A place in AppKit's coordinates, from the bottom left of the first screen.
  private static func cocoa(_ area: CGRect) -> NSRect {
    let height = NSScreen.screens.first?.frame.height ?? 0
    return NSRect(x: area.minX, y: height - area.maxY, width: area.width, height: area.height)
  }

  // The corner of the first screen farthest from the point, in AppKit's coordinates.
  private static func aside(from point: CGPoint) -> NSPoint {
    let frame = NSScreen.screens.first?.frame ?? .zero
    let left = point.x > frame.midX
    let top = point.y > frame.midY
    return NSPoint(x: left ? frame.minX : frame.maxX - side, y: top ? frame.maxY - side : frame.minY)
  }
}
