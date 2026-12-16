import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoApp

@MainActor
@Suite(.serialized)
final class ViewerControllerTests {
  private let choices = PreferenceStore.inMemory()

  @Test("the main window follows a visit through the controller, from its start to how it ended")
  func follows() async throws {
    let preferences = Preferences(choices)
    let controller = unreachable(preferences)
    var ended: [Bool?] = []
    let following = follow {
      controller.visit.shown?.ended
    } apply: {
      ended.append($0)
    }
    defer { following.stop() }
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { ended.last == true }
    #expect(ended.first == .some(nil))
    #expect(controller.visit.visiting == nil)
    #expect(controller.visit.connection == .idle)
  }

  @Test("the main window's card draws a name or control shortcut chosen meanwhile at once, and stats as chosen")
  func followsChoices() async throws {
    let preferences = Preferences(choices)
    preferences.showStats = true
    let controller = unreachable(preferences)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { controller.visit.visiting == nil }
    #expect(controller.visit.shown?.chrome.showsStats == true)
    #expect(controller.visit.menu.showsStats)
    let id = try #require(controller.visit.shown?.choiceID)
    preferences.looks.keep(MacLook(name: "Office"), for: id)
    await eventually { controller.visit.shown?.chrome.name == "Office" }
    preferences.controlShortcut = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])
    let keys = preferences.controlShortcut.capped
    await eventually { controller.visit.shown?.chrome.controlNote.keys == keys }
  }

  // The main window's controller on a real pane, where no Mac is ever reached.
  private func unreachable(_ preferences: Preferences) -> ViewerController {
    let identity = Identity.sample("home")
    let thisMac = ThisMac(
      name: "home",
      identity: identity,
      store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    )
    return ViewerController(
      thisMac: thisMac,
      preferences: preferences,
      pane: .bare(preferences),
      dial: { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) },
      signals: .coolMac,
      asks: ViewerAsks(present: {}, download: {}, changed: {})
    )
  }
}
