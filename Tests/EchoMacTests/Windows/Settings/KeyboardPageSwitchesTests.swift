import AppKit
import EchoFront
import EchoFrontTestSupport
import SwiftUI
import Testing

@testable import EchoMac
@testable import EchoUI

/// The Keyboard page's switches, clicked as a person clicks them: each switch the page shows sends its own event once.
@MainActor
struct KeyboardPageSwitchesTests {
  @Test("the Mac's Keyboard sends Start in Control, system shortcuts and Zoom to Type once each, which Settings keeps")
  func macSwitches() throws {
    let store = PreferenceStore.inMemory()
    let preferences = Preferences(store)
    #expect(!preferences.startsInControl)
    #expect(preferences.systemShortcuts)
    #expect(!preferences.zoomsToType)
    let page = SettingsPresenter.keyboardPage(
      preferences.values,
      recording: false,
      typed: nil,
      accessibility: true,
      macOS: OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
    )
    var sent: [SettingsEvent] = []
    let host = NSHostingView(rootView: KeyboardPage(state: page) { sent.append($0) })
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: CGSize(width: SettingsLayout.column, height: SettingsLayout.column)),
      styleMask: [.titled],
      backing: .buffered,
      defer: true
    )
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    let switches = Self.switches(in: host)
    for control in switches {
      control.performClick(nil)
    }
    window.close()
    #expect(switches.count == 3)
    #expect(sent == [.startInControl(true), .systemShortcuts(false), .zoomToType(true)])
    let handler = SettingsHandler.bare(preferences)
    for event in sent {
      handler.handle(event, from: .settings)
    }
    #expect(preferences.startsInControl)
    #expect(!preferences.systemShortcuts)
    #expect(preferences.zoomsToType)
    let kept = Preferences(store)
    #expect(kept.startsInControl)
    #expect(!kept.systemShortcuts)
    #expect(kept.zoomsToType)
  }

  // The switches under `view`, in the order they stand.
  private static func switches(in view: NSView) -> [NSSwitch] {
    view.subviews.flatMap { child in
      guard let control = child as? NSSwitch else {
        return switches(in: child)
      }
      return [control]
    }
  }
}
