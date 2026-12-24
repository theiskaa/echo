import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoUI
import Foundation
import Testing

@testable import EchoFront
@testable import EchoLink
@testable import EchoMobile

/// What a read of the paired list, a Forget and a Rename… do with the names, icons and other choices kept for a Mac,
/// on iPhone and iPad.
@MainActor
struct MobileControllerMacsTests {
  private let choices = PreferenceStore.inMemory()
  private let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
  private let mini = PairedMac(name: "Mini", address: "Mini.local", key: .sample("Mini"), mayConnectHere: false)

  // A window over these paired Macs whose preferences were first set by `before`, its scene active and its paired Macs
  // read.
  private func window(
    _ paired: [PairedMac],
    before: (MobilePreferences) -> Void = { _ in }
  ) async throws -> (MobileController, MobilePreferences) {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let preferences = MobilePreferences.introduced(choices, kind: .iPad)
    before(preferences)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPad,
      search: MacSearch(nearby: Nearby { [] }, tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in .noAnswer }),
      preferences: preferences,
      seams: .test(clock: ManualClock(), dial: { _, _, _, _, _ throws(LinkError) in throw .closed })
    )
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == paired.count }
    return (controller, preferences)
  }

  @Test("a Mac's row says when it was last opened by the device's date: just now at that very date, or how long before")
  func openedAgoByTheDevice() async throws {
    let (controller, _) = try await window([studio, mini]) { kept in
      kept.lastOpened[studio.choiceID] = MobileSeams.testDate
      kept.lastOpened[mini.choiceID] = MobileSeams.testDate.addingTimeInterval(-25 * 60)
    }
    await eventually {
      controller.state.home.everyMac.map(\.summary.line) == [
        "Can't reach · opened just now", "Can't reach · opened 25\u{00A0}min ago",
      ]
    }
  }

  @Test("a read of the paired list gives a Mac the name chosen at its address before it paired, as on a Mac")
  func readAdoptsNames() async throws {
    let (controller, preferences) = try await window([studio]) {
      $0.macLooks.keep(MacLook(name: "Desk", icon: .iMac), for: "Studio.local")
    }
    #expect(preferences.macLooks.look(of: studio) == MacLook(name: "Desk", icon: .iMac))
    #expect(preferences.macLooks.look("Studio.local") == MacLook())
    #expect(controller.state.home.everyMac.map(\.summary.name) == ["Desk"])
    let kept = MobilePreferences(choices, kind: .iPad)
    #expect(kept.macLooks.look(of: studio) == MacLook(name: "Desk", icon: .iMac))
  }

  @Test("Forget clears the Mac's look, pointing, zooms and Line under its key and its address, and no other Mac's")
  func forgetClearsEveryChoice() async throws {
    let zoom = ["1": KeptZoom(zoom: 2, middle: .zero)]
    let (controller, preferences) = try await window([studio, mini]) { kept in
      for key in [studio.choiceID, "Studio.local", mini.choiceID] {
        kept.macLooks.keep(MacLook(name: key), for: key)
        kept.pointing[key] = .touch
        kept.zooms[key] = zoom
        kept.lines.insert(key)
      }
    }
    controller.send(.settings(.forgetOpened(studio.choiceID)))
    await eventually { controller.state.home.everyMac.count == 1 }
    let kept = MobilePreferences(choices, kind: .iPad)
    for key in [studio.choiceID, "Studio.local"] {
      #expect(kept.macLooks.look(key) == MacLook())
      #expect(kept.pointing[key] == nil)
      #expect(kept.zooms[key] == nil)
      #expect(!kept.lines.contains(key))
    }
    #expect(kept.macLooks.look(mini.choiceID) == MacLook(name: mini.choiceID))
    #expect(kept.pointing[mini.choiceID] == .touch)
    #expect(kept.zooms[mini.choiceID] == zoom)
    #expect(kept.lines == [mini.choiceID])
    #expect(preferences.macLooks == kept.macLooks)
  }

  @Test("Rename from a Mac's row or its page starts from its own name and the name and icon chosen for it")
  func renameStarts() async throws {
    let (controller, _) = try await window([studio]) {
      $0.macLooks.keep(MacLook(name: "Desk", icon: .iMac), for: studio.choiceID)
    }
    controller.send(.main(.edit(.mac("Studio.local"), .onRow)))
    let row = try #require(controller.state.home.editor)
    #expect(row.name == "Desk")
    #expect(row.placeholder == "Studio")
    #expect(row.icon == .iMac)
    controller.send(.main(.editor(.cancel)))
    controller.send(.main(.select(.mac("Studio.local"))))
    controller.send(.main(.edit(.mac("Studio.local"), .onPage)))
    guard case .mac(let shown) = controller.state.stage else {
      Issue.record("Studio's page didn't show")
      return
    }
    let page = try #require(shown.page.editor)
    #expect(page.name == "Desk")
    #expect(page.placeholder == "Studio")
    #expect(page.icon == .iMac)
  }
}
