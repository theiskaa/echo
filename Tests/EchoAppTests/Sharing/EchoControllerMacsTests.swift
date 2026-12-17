import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoApp

/// What a read of the paired list and a Forget change in the names and icons the person chose, on a Mac.
@MainActor
struct EchoControllerMacsTests {
  private let choices = PreferenceStore.inMemory()
  private let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: true)

  // Echo with a key and these Macs paired, its preferences the test's, not sharing.
  private func keyed(_ paired: [PairedMac], _ preferences: Preferences) async throws -> EchoController {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    return EchoController(
      thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
      tailnet: Tailnet { [] },
      nearby: Nearby { [] },
      preferences: preferences,
      hidden: HiddenWindows(),
      makeViewer: { thisMac, onChange in
        ViewerController(
          thisMac: thisMac,
          preferences: preferences,
          pane: .bare(preferences),
          signals: .coolMac,
          asks: ViewerAsks(present: {}, download: {}, changed: onChange)
        )
      },
      folders: DropFolders(
        arrivals: folder.appending(path: "Arriving", directoryHint: .isDirectory),
        kept: folder.appending(path: "Dropped", directoryHint: .isDirectory),
        sent: folder.appending(path: "Sent", directoryHint: .isDirectory)
      )
    )
  }

  @Test("a read of the paired list gives a Mac the name chosen at its address before it paired, by its key")
  func readAdoptsNames() async throws {
    let preferences = Preferences(choices)
    preferences.looks.keep(MacLook(name: "Desk"), for: "work.local")
    let echo = try await keyed([work], preferences)
    await eventually { echo.macs.count == 1 }
    #expect(preferences.looks.look(of: work) == MacLook(name: "Desk"))
    #expect(preferences.looks.look("work.local") == MacLook())
  }

  @Test("forgetting one way of a Mac paired both ways keeps its look; forgetting the other drops it and its address's")
  func forgetBothWays() async throws {
    let preferences = Preferences(choices)
    preferences.looks.keep(MacLook(name: "Desk", icon: .iMac), for: work.choiceID)
    preferences.looks.keep(MacLook(name: "Old"), for: "work.local")
    let echo = try await keyed([work], preferences)
    await eventually { echo.macs.count == 1 }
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
    await eventually { echo.macs.count == 1 }
    echo.send(.forgetOpened(id: opened.rowID))
    await eventually { echo.macs.isEmpty }
    #expect(preferences.looks == MacLooks())
  }

  @Test("a Mac forgotten every way takes the zooms kept for its displays with it, and its address's, and no other's")
  func forgetZooms() async throws {
    let preferences = Preferences(choices)
    let opened = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let kept = KeptZoom(zoom: 1.5, middle: CGPoint(x: 0.25, y: 0.75))
    preferences.zooms = [opened.choiceID: ["1": kept], "work.local": ["2": kept], "studio.local": ["1": kept]]
    let echo = try await keyed([opened], preferences)
    await eventually { echo.macs.count == 1 }
    echo.send(.forgetOpened(id: opened.rowID))
    await eventually { echo.macs.isEmpty }
    #expect(preferences.zooms == ["studio.local": ["1": kept]])
  }
}
