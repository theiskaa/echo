import AppKit
import EchoFront
import EchoHost
import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMac

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct PersonWatchTests {
  // A key window that says it is in full screen.
  private final class FullScreenWindow: NSWindow {
    override var styleMask: NSWindow.StyleMask {
      get { [.fullScreen] }
      set {}
    }

    override var isKeyWindow: Bool {
      true
    }

    override var isOnActiveSpace: Bool {
      true
    }
  }

  private let window = KeyWindow()
  private let center = NotificationCenter()

  // The watch as a viewer controls this Mac and gave the window the keys.
  private func viewed(_ window: NSWindow, echoHasKeys: @escaping () -> Bool = { false }) -> PersonWatch {
    let watch = PersonWatch(
      window: { window },
      elapsed: { .zero },
      holdsButton: { false },
      center: center,
      echoHasKeys: echoHasKeys
    )
    watch.viewed(by: HostState.usingKey)
    return watch
  }

  @Test("a press, a key, a scroll or a moved pointer is the person's doing; a still one or ⇧ alone may be nobody's")
  func doings() throws {
    let still = try NSEvent.byPerson(.mouse(.mouseMoved, at: .zero, in: window))
    let doings = [
      try NSEvent.byPerson(.mouse(.leftMouseDown, at: .zero, in: window)),
      try NSEvent.byPerson(.mouse(.rightMouseUp, at: .zero, in: window)),
      try NSEvent.byPerson(.stroke(KeyCode.c, "c", window: window.windowNumber)),
      try NSEvent.changed(still) { $0.type = .scrollWheel },
      try NSEvent.changed(still) { $0.setIntegerValueField(.mouseEventDeltaX, value: 1) },
      // Universal Control moves the pointer with no distance told.
      try NSEvent.changed(still) { $0.setIntegerValueField(.eventSourceUnixProcessID, value: 1) },
    ]
    for event in doings {
      let watch = viewed(window)
      watch.came(event)
      #expect(watch.rule.hasPerson, "\(event)")
    }
    let number = window.windowNumber
    let shift = try NSEvent.stroke(KeyCode.leftShift, "", with: .flagsChanged, flags: .shift, window: number)
    for event in [still, try NSEvent.byPerson(shift)] {
      let watch = viewed(window)
      watch.came(event)
      #expect(!watch.rule.hasPerson, "\(event)")
    }
  }

  @Test("a click or a move AppKit makes in Echo's own process, as for a click on the glyph on macOS 27, is nobody's")
  func madeByAppKit() throws {
    let move = try NSEvent.changed(.mouse(.mouseMoved, at: .zero, in: window)) {
      $0.setIntegerValueField(.mouseEventDeltaX, value: 1)
    }
    for event in [try NSEvent.mouse(.leftMouseDown, at: .zero, in: window), move] {
      let watch = viewed(window)
      watch.came(event)
      #expect(!watch.rule.hasPerson, "\(event)")
    }
  }

  @Test("a scroll another program posts is nobody's, as one that smooths scrolling posts its own for a viewer's too")
  func smoothedScroll() throws {
    let scroll = try NSEvent.changed(.byPerson(.mouse(.mouseMoved, at: .zero, in: window))) {
      $0.type = .scrollWheel
      $0.setIntegerValueField(.eventSourceUnixProcessID, value: 1)
    }
    let watch = viewed(window)
    watch.came(scroll)
    #expect(!watch.rule.hasPerson)
  }

  @Test("the viewer told again, as once it drops a file, leaves the person at the window; another in its place doesn't")
  func anotherViewer() throws {
    let watch = viewed(window)
    watch.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    watch.viewed(by: HostState.usingKey)
    #expect(watch.rule.hasPerson)
    watch.viewed(by: KeyHash(bytes: Data("desk".utf8)))
    #expect(!watch.rule.hasPerson)
  }

  @Test("the palette over the window is part of it, and its title bar in full screen; another window of Echo's isn't")
  func partOfWindow() throws {
    let palette = KeyWindow()
    window.addChildWindow(palette, ordered: .above)
    let other = KeyWindow()
    let onPalette = viewed(window)
    onPalette.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: palette)))
    #expect(onPalette.rule.hasPerson)
    window.removeChildWindow(palette)
    let elsewhere = viewed(window)
    elsewhere.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: other)))
    #expect(!elsewhere.rule.hasPerson)
    let full = FullScreenWindow()
    full.setFrame(CGRect(x: 0, y: 0, width: 100, height: 100), display: false)
    let onBar = viewed(full)
    onBar.came(try .byPerson(.mouse(.leftMouseDown, at: other.convertPoint(fromScreen: .zero), in: other)))
    #expect(onBar.rule.hasPerson)
  }

  @Test("the keys handed to the palette or Settings and back leave the person at the window; to another app, nobody")
  func keysHandedOver() async throws {
    let palette = KeyWindow()
    let settings = KeyWindow()
    palette.key = false
    settings.key = false
    window.addChildWindow(palette, ordered: .above)
    let watch = viewed(window) { settings.key }
    let told = Told<Bool>()
    watch.changed = { told.record(watch.rule.mayControl) }
    watch.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    for other in [palette, settings] {
      hand(from: window, to: other)
      // The turn's end, which the watch waited for before this did.
      await Task {}.value
      hand(from: other, to: window)
      await Task {}.value
    }
    #expect(told.all == [true])
    hand(from: window, to: nil)
    await told.until { told.all == [true, false] }
    hand(from: nil, to: window)
    #expect(!watch.rule.hasPerson)
  }

  @Test("the window of a Mac locked meanwhile has nobody at it, though macOS leaves it the keys")
  func lockedMeanwhile() async throws {
    var locked = false
    let watch = viewed(window)
    watch.isAway = { locked }
    watch.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    locked = true
    watch.keysMoved()
    await Task {}.value
    locked = false
    watch.keysMoved()
    #expect(!watch.rule.hasPerson)
  }

  @Test("who takes the window into full screen is still at it as it lands with the keys, and gone if it lands without")
  func fullScreen() async throws {
    let watch = viewed(window)
    watch.came(try .byPerson(.mouse(.leftMouseDown, at: .zero, in: window)))
    for landsWithKeys in [true, false] {
      watch.isOnItsWay = true
      // Its Space isn't the one on screen yet.
      window.onSpace = false
      watch.keysMoved()
      await Task {}.value
      window.onSpace = landsWithKeys
      watch.isOnItsWay = false
      await Task {}.value
      #expect(watch.rule.hasPerson == landsWithKeys)
    }
  }

  // The keys going from one of Echo's windows to another, or to another app's or back, as AppKit tells it: all in one
  // turn.
  private func hand(from old: KeyWindow?, to new: KeyWindow?) {
    if let old {
      old.key = false
      center.post(name: NSWindow.didResignKeyNotification, object: old)
    }
    if let new {
      new.key = true
      center.post(name: NSWindow.didBecomeKeyNotification, object: new)
    }
  }
}
