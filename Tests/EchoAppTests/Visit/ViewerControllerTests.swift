import EchoHost
import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoApp

// One fixed domain, emptied after each test, one test at a time: macOS keeps a file for every domain ever named.
@MainActor
@Suite(.serialized)
final class ViewerControllerTests {
  private nonisolated static let suite = "echo-tests-viewer"

  deinit {
    UserDefaults(suiteName: Self.suite)?
      .removePersistentDomain(forName: Self.suite)
  }

  @Test("the main window follows a visit through the controller, from its start to how it ended")
  func follows() async throws {
    let identity = Identity.sample("home")
    let thisMac = ThisMac(
      name: "home",
      identity: identity,
      store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    )
    let preferences = Preferences(try #require(UserDefaults(suiteName: Self.suite)))
    let controller = ViewerController(
      thisMac: thisMac,
      preferences: preferences,
      pane: PicturePane(preferences: preferences, leftOut: HiddenWindows()),
      dial: { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) },
      present: {},
      download: {},
      onChange: {}
    )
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
}
