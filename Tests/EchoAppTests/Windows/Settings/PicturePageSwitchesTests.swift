import AppKit
import EchoFront
import EchoFrontTestSupport
import SwiftUI
import Testing

@testable import EchoApp
@testable import EchoUI

/// The Picture page's switches, clicked as a person clicks them: each switch the page shows sends its own event once,
/// and a switch it doesn't show sends nothing.
@MainActor
struct PicturePageSwitchesTests {
  private let stats = SwitchRowState(title: "Show Stats", detail: nil, isOn: false)
  private let energy = SwitchRowState(title: "Save Energy", detail: "Automatically", isOn: true)

  // Draws the page in a window never shown, clicks each of its switches once in the order they stand, and returns how
  // many it showed and what they sent.
  private func clickEach(_ state: PicturePageState, look: FormLook = .card) -> (switches: Int, sent: [PictureEvent]) {
    var sent: [PictureEvent] = []
    let host = NSHostingView(rootView: PicturePage(state: state, look: look) { sent.append($0) })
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

  @Test("with both rows, Show Stats then Save Energy each send their own event once")
  func both() {
    let page = PicturePagePresenter.page(stats: ("While you watch", stats), saveEnergy: (energy, "Saves"))
    let clicked = clickEach(page)
    #expect(clicked.switches == 2)
    #expect(clicked.sent == [.showStats(true), .saveEnergy(false)])
  }

  @Test("with Show Stats alone, only Show Stats sends, once")
  func statsOnly() {
    let clicked = clickEach(PicturePagePresenter.page(stats: ("While you watch", stats), saveEnergy: nil))
    #expect(clicked.switches == 1)
    #expect(clicked.sent == [.showStats(true)])
  }

  @Test("with Save Energy alone, as on an iPad, only Save Energy sends, once")
  func energyOnly() {
    let clicked = clickEach(PicturePagePresenter.page(stats: nil, saveEnergy: (energy, "Saves")), look: .sheet)
    #expect(clicked.switches == 1)
    #expect(clicked.sent == [.saveEnergy(false)])
  }

  @Test("with neither row there is no switch, and nothing is sent")
  func neither() {
    let clicked = clickEach(PicturePagePresenter.page(stats: nil, saveEnergy: nil))
    #expect(clicked.switches == 0)
    #expect(clicked.sent.isEmpty)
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
    let state = SettingsPresenter.state(
      session: SettingsSession(history: SettingsHistory(.picture), query: ""),
      facts: SettingsFacts(
        sharing: true,
        name: "Home",
        macs: [],
        preferences: preferences.values,
        permissions: [:],
        openAtLogin: false,
        version: ("1.0", "1"),
        updates: false,
        macOS: OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
      )
    )
    guard case .picture(let page) = state.pages.first(where: { $0.section == .picture })?.content else {
      return nil
    }
    return page
  }
}
