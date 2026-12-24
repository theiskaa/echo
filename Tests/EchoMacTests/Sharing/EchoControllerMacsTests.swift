import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMac

/// What a read of the paired list and a Forget change in the names and icons the person chose, on a Mac.
@MainActor
struct EchoControllerMacsTests {
  private let choices = PreferenceStore.inMemory()
  private let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: true)

  // Echo with a key and these Macs paired, read, its preferences the test's, not sharing.
  private func keyed(_ paired: [PairedMac], _ preferences: Preferences) async throws -> EchoController {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let echo = EchoController.keyed(store, preferences: preferences, identity: identity)
    await eventually { echo.macs.count == paired.count }
    return echo
  }

  @Test("a read of the paired list gives a Mac the name chosen at its address before it paired, by its key")
  func readAdoptsNames() async throws {
    let preferences = Preferences(choices)
    preferences.looks.keep(MacLook(name: "Desk"), for: "work.local")
    _ = try await keyed([work], preferences)
    #expect(preferences.looks.look(of: work) == MacLook(name: "Desk"))
    #expect(preferences.looks.look("work.local") == MacLook())
  }

  @Test("forgetting one way of a Mac paired both ways keeps its look; forgetting the other drops it and its address's")
  func forgetBothWays() async throws {
    let preferences = Preferences(choices)
    preferences.looks.keep(MacLook(name: "Desk", icon: .iMac), for: work.choiceID)
    preferences.looks.keep(MacLook(name: "Old"), for: "work.local")
    let echo = try await keyed([work], preferences)
    echo.send(.forget(id: work.rowID))
    await eventually { echo.macs.first?.mayConnectHere == false }
    #expect(preferences.looks.look(of: work) == MacLook(name: "Desk", icon: .iMac))
    #expect(preferences.looks.look("work.local") == MacLook(name: "Old"))
    echo.send(.forgetOpened(id: work.rowID))
    await eventually { echo.macs.isEmpty }
    #expect(preferences.looks == MacLooks())
  }

  @Test("forgetting the only way a Mac is paired drops its look at once, and its address's")
  func forgetOnlyWay() async throws {
    let preferences = Preferences(choices)
    let opened = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    preferences.looks.keep(MacLook(name: "Desk"), for: opened.choiceID)
    preferences.looks.keep(MacLook(name: "Old"), for: "work.local")
    let echo = try await keyed([opened], preferences)
    echo.send(.forgetOpened(id: opened.rowID))
    await eventually { echo.macs.isEmpty }
    #expect(preferences.looks == MacLooks())
  }

  @Test("a name still being typed as its Mac is forgotten isn't kept for it, and one for a Mac only found nearby is")
  func keepsNoneForgotten() async throws {
    let preferences = Preferences(choices)
    let echo = try await keyed([], preferences)
    await echo.refreshMacs()
    for id in [work.choiceID, "den.local"] {
      echo.send(.keepLook(MacLook(name: "Desk"), id: id))
    }
    #expect(preferences.looks.look(of: work) == MacLook())
    #expect(preferences.looks.look("den.local") == MacLook(name: "Desk"))
  }

  @Test("a Mac forgotten every way takes the zooms kept for its displays with it, and its address's, and no other's")
  func forgetZooms() async throws {
    let preferences = Preferences(choices)
    let opened = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let kept = KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75))
    preferences.zooms = [opened.choiceID: ["1": kept], "work.local": ["2": kept], "studio.local": ["1": kept]]
    let echo = try await keyed([opened], preferences)
    echo.send(.forgetOpened(id: opened.rowID))
    await eventually { echo.macs.isEmpty }
    #expect(preferences.zooms == ["studio.local": ["1": kept]])
  }

  @Test("no longer opening a Mac ends the visit to it while that is under way, not one that ended nor another Mac's")
  func leaves() async throws {
    let studio = PairedMac(name: "studio", address: "studio.local", key: .sample("studio"), mayConnectHere: false)
    let echo = try await keyed([work, studio], Preferences(choices))
    #expect(!echo.leaves(row: work.rowID))
    echo.viewer?.visit.shown = .office(address: "work.local", choiceID: work.choiceID)
    #expect(echo.leaves(row: work.rowID))
    #expect(!echo.leaves(row: studio.rowID))
    echo.viewer?.visit.shown = .office(ended: true, address: "work.local", choiceID: work.choiceID)
    #expect(!echo.leaves(row: work.rowID))
  }

  @Test("the menu bar panel lists five Macs at most and counts the rest, and the main window lists them all")
  func panelMost() async throws {
    let numbers = 1...7
    let paired = numbers.map {
      PairedMac(name: "Mac \($0)", address: "mac\($0).local", key: .sample("Mac \($0)"), mayConnectHere: false)
    }
    let echo = try await keyed(paired, Preferences(choices))
    let panel = echo.panel(permissions: [:], macOS: .tahoe)
    #expect(panel.macs.count == 5)
    #expect(panel.more == MenuWords.more(2))
    let window = echo.panel(looks: echo.looks, macs: echo.directory.listed, permissions: [:], macOS: .tahoe)
    #expect(window.macs.count == 7)
    #expect(window.more == nil)
  }
}
