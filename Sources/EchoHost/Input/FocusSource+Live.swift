import AppKit
import ApplicationServices
import EchoWire

extension FocusSource {
  /// What an app is observed for: focus and its focused window changing, the selection, where the caret is, moving,
  /// which typing does on every key, and the window moving or resizing.
  static let changes = [
    kAXFocusedUIElementChangedNotification, kAXFocusedWindowChangedNotification, kAXSelectedTextChangedNotification,
    kAXWindowMovedNotification, kAXWindowResizedNotification,
  ]
  // How long an app may take to answer, in seconds, so one that hangs never holds the main thread for long. The reads
  // a look makes, 1,240 of them over eight running apps on macOS 27.0.1, took a median 0.05 ms, 8 ms at the 99th
  // percentile and 15 ms at the slowest, and none ran out: an app that answers at all has this many times over. A
  // read asks nothing more once this long has gone by since it began, and observing nothing more once one ran out:
  // an app that hung partway held a read for 1.8 s and observing it for 1.3 s before that, and 0.26 s each since.
  private nonisolated static let answerWithin: Float = 0.25

  /// Until when a read that begins now may go on asking an app one thing after another.
  nonisolated static var answersUntil: ContinuousClock.Instant {
    ContinuousClock.now + .seconds(Double(answerWithin))
  }

  /// The app in front through `NSWorkspace`, its focus through Accessibility: the focused element's role, subrole,
  /// position and size, whether its value can be set and its selection, never its value, title or label. A Chromium
  /// app's own accessibility tree, which it builds only once asked, is asked for only while it is followed in front
  /// (``WebTrees``).
  static var live: FocusSource {
    let watch = UUID()
    return FocusSource(
      fronts: { changed in
        let center = NSWorkspace.shared.notificationCenter
        let token = center.addObserver(
          forName: NSWorkspace.didActivateApplicationNotification,
          object: nil,
          queue: .main
        ) { _ in
          MainActor.assumeIsolated { changed(NSWorkspace.shared.frontmostApplication?.processIdentifier) }
        }
        changed(NSWorkspace.shared.frontmostApplication?.processIdentifier)
        return { center.removeObserver(token) }
      },
      observe: observe,
      read: read,
      asks: { WebTrees.live.follow($0, by: watch) },
      after: { wait, then in
        // Unstructured: a short wait that acts only if what it serves still holds, which `then` checks.
        Task { @MainActor in
          try? await Task.sleep(for: wait)
          then()
        }
      }
    )
  }

  // What an observer calls back, kept alive by its stop.
  private final class Changed {
    let changed: @MainActor () -> Void

    init(_ changed: @escaping @MainActor () -> Void) {
      self.changed = changed
    }
  }

  private static func observe(
    _ app: pid_t,
    _ changed: @escaping @MainActor () -> Void
  ) -> (() -> Void)? {
    var made: AXObserver?
    // Unsafe: the observer is written through a pointer to a local that outlives the call; the callback is called on
    // the main run loop, with the `Changed` its stop keeps alive.
    let created = unsafe AXObserverCreate(
      app,
      { _, _, _, context in
        guard let context = unsafe context else {
          return
        }
        let called = unsafe Unmanaged<Changed>.fromOpaque(context)
          .takeUnretainedValue()
        MainActor.assumeIsolated { called.changed() }
      },
      &made
    )
    guard created == .success, let observer = made else {
      return nil
    }
    let element = answering(AXUIElementCreateApplication(app))
    let called = Changed(changed)
    // Unsafe: the pointer is to `called`, which the stop below keeps alive for as long as the observer may call.
    let context = unsafe Unmanaged.passUnretained(called)
      .toOpaque()
    var added: [String] = []
    for name in changes {
      let answered = unsafe AXObserverAddNotification(observer, element, name as CFString, context)
      if answered == .success {
        added.append(name)
      }
      // An app that hangs would run out the time of each one left.
      if answered == .cannotComplete {
        break
      }
    }
    guard !added.isEmpty else {
      return nil
    }
    let source = AXObserverGetRunLoopSource(observer)
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    return {
      for name in added {
        AXObserverRemoveNotification(observer, element, name as CFString)
      }
      CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
      withExtendedLifetime(called) {}
    }
  }

  // The focused element is asked of the system-wide element first, which names it in whichever app holds the
  // keyboard's focus, Spotlight's panel among them; where that fails, of the app in front. The time to answer set on
  // the system-wide element is every element's in Echo, the same as each one's here. An app that didn't answer in
  // time, one ask or all of them together, is asked nothing more.
  private static func read(_ front: pid_t?) -> FocusRead {
    let until = answersUntil
    var (found, element) = focused(in: answering(AXUIElementCreateSystemWide()))
    var app = element.flatMap(owner)
    if app == nil, let front {
      if ContinuousClock.now < until {
        (found, element) = focused(in: answering(AXUIElementCreateApplication(front)))
      }
      app = front
    }
    guard let app else {
      return FocusRead()
    }
    guard found != .cannotComplete else {
      return FocusRead(app: app, timedOut: true)
    }
    let focusedWindow = child(of: answering(AXUIElementCreateApplication(app)), kAXFocusedWindowAttribute, until)
    let window = focusedWindow.flatMap { frame(of: $0, until) }
    var read = FocusRead(app: app, window: window, field: found == .noValue ? .notText : .unknown)
    if let element {
      let range = attribute(of: element, kAXSelectedTextRangeAttribute, until)
      read = FocusRead(
        app: app,
        element: element,
        frame: frame(of: element, until),
        window: window,
        caret: range.flatMap { caret(of: element, $0, until) },
        // Echo's own windows take nothing it posts.
        field: app == getpid() ? .unknown : field(of: element, selects: range != nil, until)
      )
    }
    return ContinuousClock.now < until ? read : FocusRead(app: app, timedOut: true)
  }

  private static func focused(in element: AXUIElement) -> (AXError, AXUIElement?) {
    var value: CFTypeRef?
    // Unsafe: the value is written through a pointer to a local that outlives the call.
    let read = unsafe AXUIElementCopyAttributeValue(element, kAXFocusedUIElementAttribute as CFString, &value)
    guard read == .success, let value, CFGetTypeID(value) == AXUIElementGetTypeID() else {
      return (read, nil)
    }
    // Unsafe: its type was just checked.
    return (read, answering(unsafe unsafeDowncast(value, to: AXUIElement.self)))
  }

  private static func owner(of element: AXUIElement) -> pid_t? {
    var app: pid_t = 0
    // Unsafe: the app is written through a pointer to a local that outlives the call.
    return unsafe AXUIElementGetPid(element, &app) == .success ? app : nil
  }

  // Whether the element takes typing, from its role, subrole, whether its value can be set and whether it selects;
  // WebKit's editable ancestor only when nothing else said it does.
  private static func field(
    of element: AXUIElement,
    selects: Bool,
    _ until: ContinuousClock.Instant
  ) -> Focus.Field {
    guard ContinuousClock.now < until else {
      return .unknown
    }
    var settable = DarwinBoolean(false)
    // Unsafe: the answer is written through a pointer to a local that outlives the call.
    let asked = unsafe AXUIElementIsAttributeSettable(element, kAXValueAttribute as CFString, &settable)
    return Focus.Field(
      role: attribute(of: element, kAXRoleAttribute, until) as? String ?? "",
      subrole: attribute(of: element, kAXSubroleAttribute, until) as? String ?? "",
      settable: asked == .success && settable.boolValue,
      selects: selects,
      editableAncestor: attribute(of: element, "AXEditableAncestor", until) != nil
    )
  }

  // Where an element is, a window among them: its position and size only.
  private static func frame(of element: AXUIElement, _ until: ContinuousClock.Instant) -> CGRect? {
    guard let position = attribute(of: element, kAXPositionAttribute, until),
      let size = attribute(of: element, kAXSizeAttribute, until),
      let origin = value(position, .cgPoint, CGPoint.zero),
      let extent = value(size, .cgSize, CGSize.zero)
    else {
      return nil
    }
    return CGRect(origin: origin, size: extent)
  }

  // Where the selection is: for none selected, the caret.
  private static func caret(
    of element: AXUIElement,
    _ range: CFTypeRef,
    _ until: ContinuousClock.Instant
  ) -> CGRect? {
    guard ContinuousClock.now < until else {
      return nil
    }
    var bounds: CFTypeRef?
    // Unsafe: the bounds are written through a pointer to a local that outlives the call.
    let read = unsafe AXUIElementCopyParameterizedAttributeValue(
      element,
      kAXBoundsForRangeParameterizedAttribute as CFString,
      range,
      &bounds
    )
    guard read == .success, let bounds else {
      return nil
    }
    return value(bounds, .cgRect, CGRect.zero)
  }

  private static func child(
    of element: AXUIElement,
    _ name: String,
    _ until: ContinuousClock.Instant
  ) -> AXUIElement? {
    guard let value = attribute(of: element, name, until), CFGetTypeID(value) == AXUIElementGetTypeID() else {
      return nil
    }
    // Unsafe: its type was just checked.
    return answering(unsafe unsafeDowncast(value, to: AXUIElement.self))
  }

  // An attribute of an element; nil once the read has gone on for as long as it may, too.
  private static func attribute(
    of element: AXUIElement,
    _ name: String,
    _ until: ContinuousClock.Instant
  ) -> CFTypeRef? {
    guard ContinuousClock.now < until else {
      return nil
    }
    let (read, value) = answer(of: element, name)
    return read == .success ? value : nil
  }

  /// An attribute of an element, and how it answered.
  ///
  /// - Parameters:
  ///   - element: The element.
  ///   - name: The attribute's name.
  /// - Returns: How it answered, and its value where it did.
  nonisolated static func answer(of element: AXUIElement, _ name: String) -> (AXError, CFTypeRef?) {
    var value: CFTypeRef?
    // Unsafe: the value is written through a pointer to a local that outlives the call.
    let read = unsafe AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return (read, value)
  }

  /// A point, a size, a range or a frame out of an answer.
  ///
  /// - Parameters:
  ///   - reference: The answer; nil for none.
  ///   - type: What it is to be.
  ///   - empty: One to read it into.
  /// - Returns: It; nil when the answer is something else.
  nonisolated static func value<Value: BitwiseCopyable>(_ reference: CFTypeRef?, _ type: AXValueType, _ empty: Value)
    -> Value?
  {
    guard let reference, CFGetTypeID(reference) == AXValueGetTypeID() else {
      return nil
    }
    var value = empty
    // Unsafe: its type was just checked, and the value is written through a pointer to a local of the type asked
    // for.
    guard unsafe AXValueGetValue(unsafeDowncast(reference, to: AXValue.self), type, &value) else {
      return nil
    }
    return value
  }

  /// The element, asked to answer within the time any read of Echo's waits.
  ///
  /// - Parameter element: The element.
  /// - Returns: The element.
  nonisolated static func answering(_ element: AXUIElement) -> AXUIElement {
    AXUIElementSetMessagingTimeout(element, answerWithin)
    return element
  }
}
