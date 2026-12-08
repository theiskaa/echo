import AppKit
import ApplicationServices

extension FocusSource {
  // What an app is observed for: focus or the selection, where the caret is, moving, and its focused window changing,
  // moving or resizing.
  private static let notifications = [
    kAXFocusedUIElementChangedNotification, kAXSelectedTextChangedNotification, kAXFocusedWindowChangedNotification,
    kAXWindowMovedNotification, kAXWindowResizedNotification,
  ]
  // How long an app may take to answer, in seconds, so one that hangs never holds the main thread for long. Not
  // measured: a guess.
  private static let answerWithin: Float = 0.25

  /// The app in front through `NSWorkspace`, its focus through Accessibility. Nothing here switches on an app's own
  /// accessibility tree (`AXManualAccessibility`), which costs that app dearly.
  static var live: FocusSource {
    FocusSource(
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
      rects: rects
    )
  }

  // What an observer calls back, kept alive by its stop.
  private final class Changed {
    let changed: @MainActor () -> Void

    init(_ changed: @escaping @MainActor () -> Void) {
      self.changed = changed
    }
  }

  private static func observe(_ app: pid_t, _ changed: @escaping @MainActor () -> Void) -> (() -> Void)? {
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
    let added = notifications.filter { name in
      unsafe AXObserverAddNotification(observer, element, name as CFString, context) == .success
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

  private static func rects(_ app: pid_t) -> (window: CGRect?, caret: CGRect?) {
    let element = answering(AXUIElementCreateApplication(app))
    let window = child(of: element, kAXFocusedWindowAttribute)
    let focused = child(of: element, kAXFocusedUIElementAttribute)
    return (window.flatMap(frame), focused.flatMap(caret))
  }

  private static func frame(of window: AXUIElement) -> CGRect? {
    guard let position = attribute(of: window, kAXPositionAttribute),
      let size = attribute(of: window, kAXSizeAttribute),
      let origin = value(position, .cgPoint, CGPoint.zero),
      let extent = value(size, .cgSize, CGSize.zero)
    else {
      return nil
    }
    return CGRect(origin: origin, size: extent)
  }

  // Where the selection is: for none selected, the caret.
  private static func caret(of element: AXUIElement) -> CGRect? {
    guard let range = attribute(of: element, kAXSelectedTextRangeAttribute) else {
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

  private static func child(of element: AXUIElement, _ name: String) -> AXUIElement? {
    guard let value = attribute(of: element, name), CFGetTypeID(value) == AXUIElementGetTypeID() else {
      return nil
    }
    // Unsafe: its type was just checked.
    return answering(unsafe unsafeDowncast(value, to: AXUIElement.self))
  }

  private static func attribute(of element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    // Unsafe: the value is written through a pointer to a local that outlives the call.
    guard unsafe AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else {
      return nil
    }
    return value
  }

  private static func value<Value: BitwiseCopyable>(_ reference: CFTypeRef, _ type: AXValueType, _ empty: Value)
    -> Value?
  {
    guard CFGetTypeID(reference) == AXValueGetTypeID() else {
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

  private static func answering(_ element: AXUIElement) -> AXUIElement {
    AXUIElementSetMessagingTimeout(element, answerWithin)
    return element
  }
}
