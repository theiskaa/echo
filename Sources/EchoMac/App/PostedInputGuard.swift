import AppKit
import CoreGraphics
import EchoHost
import EchoLink

/// Drops every event Echo posted for a viewer that reaches this copy's own windows, so a viewer can never click or type
/// into them, such as to allow another Mac or to choose what new Macs may do. The person's own events pass through as
/// they are, and are told, so what only the person may do waits for them (``PersonWatch``). Each click it drops is told
/// too, so Echo can say why nothing happened.
///
/// One opening, ``DropOpening``: while a drop Echo began itself runs, its own one press into its drop panel's window,
/// and the drags and release that carry the drag the panel starts, pass for at most a second.
///
/// Two layers: a local monitor for events AppKit dispatches, on for as long as the copy runs, as the viewer can be
/// another copy's; and a tap on Echo's own process for the ones a menu, a pop-up or a held control reads in its own
/// tracking loop, which no monitor sees. The tap holds every event up for a trip to the main thread, 58 to 72 µs at the
/// median, so it is there only while this copy may post. It needs Accessibility, which posting needs too: every
/// Accessibility change makes a missing or dead one again, tried for a moment as trust can follow the notice, and so
/// does each ``arm(_:)``.
final class PostedInputGuard {
  nonisolated enum Decision: Equatable, Sendable {
    case pass
    case drop
    case resume
  }

  private let clicked: (CGPoint) -> Void
  // Read from the tap's callback, on the main thread, and from the monitor.
  nonisolated private let opening: DropOpening
  private var monitor: Any?
  private var accessibility: (any NSObjectProtocol)?
  private var rearming: Task<Void, Never>?
  // Whether this copy may post, as last told.
  private var posts = false
  private var tap: CFMachPort?
  private var source: CFRunLoopSource?

  /// Creates the guard, on until it goes, its tap once this copy may post.
  ///
  /// - Parameters:
  ///   - opening: The one way posted events reach Echo: its own drop, while it runs.
  ///   - own: Told each event AppKit gives Echo that Echo didn't post, before a window has it.
  ///   - clicked: Told where each click it drops was, as Quartz gives it.
  init(opening: DropOpening, own: @escaping (NSEvent) -> Void, clicked: @escaping (CGPoint) -> Void) {
    self.opening = opening
    self.clicked = clicked
    monitor = NSEvent.addLocalMonitorForEvents(matching: .any) { [weak self, opening] event in
      guard let quartz = event.cgEvent else {
        return event
      }
      guard Self.isPosted(quartz) else {
        own(event)
        return event
      }
      // AppKit names the window each event goes to, so here the drop's press must reach its panel's.
      guard Self.decide(quartz.type, quartz, window: event.windowNumber, opening: opening) == .drop else {
        return event
      }
      self?.dropped(quartz.type, at: quartz.location)
      return nil
    }
    // Accessibility turned on, off and on again, which can be mid-session, makes the tap anew.
    accessibility = DistributedNotificationCenter.default()
      .addObserver(forName: .accessibilityChanged, object: nil, queue: .main) { [weak self] _ in
        MainActor.assumeIsolated { self?.rearm() }
      }
  }

  isolated deinit {
    if let monitor {
      NSEvent.removeMonitor(monitor)
    }
    if let accessibility {
      DistributedNotificationCenter.default()
        .removeObserver(accessibility)
    }
    rearming?.cancel()
    stopTap()
  }

  private func rearm() {
    rearming?.cancel()
    // Unstructured: a few tries a moment apart, cancelled when the guard goes or the next change comes.
    rearming = Task { [weak self] in
      for _ in 0..<AccessibilityNotice.tries {
        guard let self, self.posts, !Task.isCancelled else {
          return
        }
        if let tap = self.tap, !CGEvent.tapIsEnabled(tap: tap) {
          self.stopTap()
        }
        self.startTap()
        if self.tap != nil {
          return
        }
        try? await Task.sleep(for: AccessibilityNotice.every)
      }
    }
  }

  /// What to do with an event on its way into Echo.
  ///
  /// - Parameters:
  ///   - type: Its type, as the tap gives it.
  ///   - event: The event.
  ///   - window: The window it goes to, by number; nil where that isn't told.
  ///   - opening: The drop under way, whose own events pass.
  /// - Returns: Pass it, drop it as one Echo posted, or turn the tap back on after macOS turned it off.
  nonisolated static func decide(
    _ type: CGEventType,
    _ event: CGEvent,
    window: Int?,
    opening: DropOpening
  ) -> Decision {
    switch type {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
      .resume
    default:
      !isPosted(event) || opening.admits(type, at: event.location, window: window) ? .pass : .drop
    }
  }

  // Whether Echo posted an event for a viewer: any other program's, as a remapper's, is the person's own.
  nonisolated private static func isPosted(_ event: CGEvent) -> Bool {
    event.getIntegerValueField(.eventSourceUserData) == InputTag.value
  }

  /// The window a mouse event reaching the tap goes to, as the window server tells it; nil when it doesn't.
  ///
  /// - Returns: The window's number, or nil.
  nonisolated static func window(of event: CGEvent) -> Int? {
    let number = event.getIntegerValueField(.mouseEventWindowUnderMousePointerThatCanHandleThisEvent)
    return number > 0 ? Int(number) : nil
  }

  /// Whether a dropped event of this type is told: a click, not a key, a move or a click's release.
  ///
  /// - Parameter type: Its type.
  /// - Returns: Whether it is a click.
  nonisolated static func tells(_ type: CGEventType) -> Bool {
    switch type {
    case .leftMouseDown, .rightMouseDown, .otherMouseDown:
      true
    default:
      false
    }
  }

  private func dropped(_ type: CGEventType, at location: CGPoint) {
    guard Self.tells(type) else {
      return
    }
    // Unstructured: a hop on the main actor that runs to its end on its own, so the tap's callback returns before the
    // note asks the window server anything; macOS turns a slow tap off, and until it is resumed posted events pass.
    Task { [weak self] in
      self?.clicked(location)
    }
  }

  /// Makes the tap if it is still missing, once Accessibility is on, or takes it away.
  ///
  /// - Parameter posts: Whether this copy may post for a viewer now (``EchoController/mayPost``).
  func arm(_ posts: Bool) {
    self.posts = posts
    if posts {
      startTap()
    } else {
      stopTap()
    }
  }

  private func startTap() {
    guard tap == nil else {
      return
    }
    // Unsafe: the tap is handed this object without retaining it; `stopTap()`, which the deinit calls, removes the tap
    // before the object goes.
    let me = unsafe Unmanaged.passUnretained(self)
      .toOpaque()
    // Accessibility is read first, as a tap asked for without it can bring up macOS's own prompt.
    guard Permission.accessibility.isOn,
      let tap = unsafe CGEvent.tapCreateForPid(
        pid: ProcessInfo.processInfo.processIdentifier,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: CGEventMask.max,
        callback: { _, type, event, info in
          // The tap is on the main run loop, so this runs on the main thread.
          guard let info = unsafe info else {
            return unsafe Unmanaged.passUnretained(event)
          }
          let guarding = unsafe Unmanaged<PostedInputGuard>.fromOpaque(info)
            .takeUnretainedValue()
          let window = PostedInputGuard.window(of: event)
          switch PostedInputGuard.decide(type, event, window: window, opening: guarding.opening) {
          case .pass:
            return unsafe Unmanaged.passUnretained(event)
          case .drop:
            let location = event.location
            MainActor.assumeIsolated { guarding.dropped(type, at: location) }
            return nil
          case .resume:
            MainActor.assumeIsolated { guarding.resume() }
            return unsafe Unmanaged.passUnretained(event)
          }
        },
        userInfo: me
      )
    else {
      Log.input.notice("No tap on Echo's own events yet: Accessibility is off")
      return
    }
    let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    self.tap = tap
    self.source = source
  }

  private func stopTap() {
    if let tap {
      CGEvent.tapEnable(tap: tap, enable: false)
      CFMachPortInvalidate(tap)
    }
    if let source {
      CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
    }
    tap = nil
    source = nil
  }

  // macOS turns a slow tap off; it is turned back on rather than let posted events through.
  private func resume() {
    if let tap {
      CGEvent.tapEnable(tap: tap, enable: true)
    }
  }
}
