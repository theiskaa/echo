import AppKit
import EchoFront
import EchoUI

/// Keeps the guide's card beside System Settings' window and shows the ghost into its list. System Settings may take a
/// moment to open: the card shows once it can sit beside it, or at the screen's left should no window come. It moves
/// with the window after, every frame while a mouse button is down, as the person drags System Settings. It runs only
/// while the guide is open.
final class GuideDock {
  /// How often the card looks for System Settings' window: 8 times a second, so it keeps up with a window moved.
  static let look = Duration.milliseconds(125)
  /// How often while a mouse button is down: a frame of a 60 Hz display, so the card moves with a window dragged.
  static let closeLook = Duration.seconds(1.0 / 60)
  /// Looks the card waits for System Settings to show a window before showing at the screen's left: 2 s, as a cold
  /// System Settings takes over a second.
  static let openPatience = 16
  /// Looks without System Settings' window, once it had one, before the guide closes: 1 s, longer than a list
  /// changing takes.
  static let patience = 8
  /// Looks the ghost waits once the card sits beside System Settings, or its shape changed: 1 s, so the list is drawn
  /// before the ghost points into it.
  static let ghostPatience = 8

  private let card: CardWindow
  private let ghost: DragGhost
  private let settingsFrame: @MainActor () -> CGRect?
  private let mouseDown: @MainActor () -> Bool
  private let pause: (Duration) async throws -> Void
  private let events: GuideDockEvents
  private var following: Task<Void, Never>?
  private var looks = DockLooks()

  /// Creates the dock, idle until ``start()``.
  ///
  /// - Parameters:
  ///   - card: The guide's window.
  ///   - ghost: The ghost.
  ///   - settingsFrame: Where System Settings' window is.
  ///   - mouseDown: Whether a mouse button is down now.
  ///   - pause: Waits from one look to the next, or throws once cancelled.
  ///   - events: What the dock asks and tells the guide.
  init(
    card: CardWindow,
    ghost: DragGhost,
    settingsFrame: @escaping @MainActor () -> CGRect? = SystemSettingsWindow.frame,
    mouseDown: @escaping @MainActor () -> Bool = { NSEvent.pressedMouseButtons != 0 },
    pause: @escaping (Duration) async throws -> Void,
    events: GuideDockEvents
  ) {
    self.card = card
    self.ghost = ghost
    self.settingsFrame = settingsFrame
    self.mouseDown = mouseDown
    self.pause = pause
    self.events = events
  }

  /// Starts following, from no place.
  func start() {
    stop()
    // Unstructured: the dock's looks, kept and cancelled by `stop()`, which the guide calls as it closes.
    following = Task { [weak self, pause] in
      while !Task.isCancelled {
        guard let step = self?.nextWait() else {
          return
        }
        do {
          try await pause(step)
        } catch {
          return
        }
        // A look whose wait ended just as the guide closed must not show the card again.
        guard let self, !Task.isCancelled else {
          return
        }
        if looks.passed(step) {
          lookOnce()
        } else {
          keepUp()
        }
      }
    }
  }

  private func nextWait() -> Duration {
    looks.wait(mouseDown: looks.isPlaced && mouseDown())
  }

  /// Stops following and hides the ghost.
  func stop() {
    following?.cancel()
    following = nil
    ghost.hide()
    looks = DockLooks()
  }

  /// A new shape of the guide: the ghost waits its moment again and its loops start over.
  func restartGhost() {
    looks.restartGhost()
    ghost.restart()
  }

  // Between looks, with a mouse button down: the card keeps to System Settings' window, nothing else.
  private func keepUp() {
    guard looks.isPlaced, let settings = settingsFrame() else {
      return
    }
    follow(settings)
  }

  private func lookOnce() {
    events.looked()
    let settings = settingsFrame()
    let screen = NSScreen.main
    switch (looks.look(hasWindow: settings != nil, hasScreen: screen != nil), settings, screen) {
    case (.lost, _, _):
      events.lost()
    case (.aside, _, let screen?):
      card.setCardOrigin(GuidePlacement.aside(card: card.card.size, visible: screen.visibleFrame))
      events.placed()
    case (.beside, let settings?, _):
      card.setCardOrigin(origin(beside: settings))
      events.placed()
    case (.follow, let settings?, _):
      follow(settings)
    default:
      break
    }
    demonstrate(settings)
  }

  private func follow(_ settings: CGRect) {
    let place = origin(beside: settings)
    switch GuidePlacement.move(from: card.card.origin, to: place) {
    case .stay:
      break
    case .jump:
      card.setCardOrigin(place)
    case .glide:
      NSAnimationContext.runAnimationGroup { context in
        context.duration = Motion.windowFit
        context.timingFunction = .strong
        let animator = card.animator()
        animator.setFrameOrigin(card.origin(around: place))
      }
    }
  }

  // The ghost shows a moment after the card sits beside System Settings, while the guide wants it and no button is
  // down (the person moving a window, or dragging Echo in).
  private func demonstrate(_ settings: CGRect?) {
    let wanted = settings != nil && looks.isPlaced && events.showsGhost() && !mouseDown()
    guard let shows = looks.ghost(hasWindow: settings != nil, wanted: wanted) else {
      return ghost.hide()
    }
    ghost.show(into: shows ? settings : nil, from: card)
  }

  // Where the card sits beside `settings`, on the screen holding most of it.
  private func origin(beside settings: CGRect) -> CGPoint {
    let overlap = { (screen: NSScreen) in
      let shared = screen.frame.intersection(settings)
      return shared.isNull ? 0 : shared.width * shared.height
    }
    let screen = NSScreen.screens.max { overlap($0) < overlap($1) }
    let visible = screen?.visibleFrame ?? settings
    return GuidePlacement.beside(card: card.card.size, settings: settings, visible: visible)
  }
}
