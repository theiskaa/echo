import AppKit
import EchoFront
import EchoFrontTestSupport
import SwiftUI
import Testing

@testable import EchoMac
@testable import EchoUI

/// The Picture page's switches, clicked as a person clicks them: each sends its own event once.
@MainActor
struct PicturePageSwitchesTests {
  // Draws the page in a window never shown, clicks each of its switches once in the order they stand, and returns how
  // many it showed and what they sent.
  private func clickEach(_ state: PicturePageState) -> (switches: Int, sent: [PictureEvent]) {
    var sent: [PictureEvent] = []
    let host = NSHostingView(rootView: PicturePage(state: state) { sent.append($0) })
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
    return (switches.count, sent)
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

  @Test("the Mac's own page turns Show Stats and Save Energy on, then off, in the person's choices, one click each")
  func macSwitches() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    #expect(!preferences.showStats)
    #expect(preferences.saveEnergy)
    for expected in [true, false] {
      let page = try #require(macPage(preferences))
      let clicked = clickEach(page)
      #expect(clicked.switches == 2)
      #expect(clicked.sent == [.showStats(expected), .saveEnergy(!expected)])
      for event in clicked.sent {
        preferences.apply(event)
      }
      #expect(preferences.showStats == expected)
      #expect(preferences.saveEnergy == !expected)
    }
  }

  // The Mac's Picture page, as its Settings draws it from the person's choices.
  private func macPage(_ preferences: Preferences) -> PicturePageState? {
    var session = SettingsSession()
    _ = session.turn(to: .picture)
    let state = SettingsPresenter.state(
      session: session,
      facts: SettingsFacts(
        sharing: true,
        name: "Home",
        macs: [],
        preferences: preferences.values,
        permissions: [:],
        openAtLogin: false,
        version: "1.0",
        updates: false,
        macOS: OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
      )
    )
    guard case .picture(let page) = state.page else {
      return nil
    }
    return page
  }
}
