import EchoFrontTestSupport
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import Foundation
import SwiftUI
import Testing

@testable import EchoFront
@testable import EchoLink
@testable import EchoMobile

@MainActor
struct MobileControllerGlanceTests {
  private let choices = PreferenceStore.inMemory()
  // The waits, and the time a scene is away, which pass only as a test moves it.
  private let clock = ManualClock()
  private let dials = Recorder<String>()
  // The far end of every link dialed, held so none closes before its test ends.
  private let macs = Recorder<EchoLink.Link>()
  private let looks = Recorder<Int>()
  // What the device says of itself, and whether anything follows it.
  private let device = SignalScript()
  private let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
  private let mini = PairedMac(name: "Mini", address: "Mini.local", key: .sample("Mini"), mayConnectHere: false)
  // Longer than a visit left carries on for.
  private let long = SceneRule.watching + .seconds(1)
  private let soon = Duration.seconds(30)

  private func id(_ mac: PairedMac) -> String {
    ListedMac.choiceID(key: mac.key)
  }

  // A window just made over Studio and Mini, its scene not yet active: every dial is recorded by its address and
  // reaches a Mac that says nothing, and every look is counted.
  private func made(
    paired: [PairedMac]? = nil,
    camera: ScanCamera = .none
  ) async throws -> (MobileController, MobilePreferences) {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired ?? [studio, mini] {
      try await store.remember(mac)
    }
    let preferences = MobilePreferences.introduced(choices, kind: .iPhone)
    let controller = MobileController(
      device: .success(ThisDevice(identity: identity, store: store)),
      kind: .iPhone,
      search: MacSearch(
        nearby: Nearby(macs: { [looks] in
          looks.record(1)
          return []
        }),
        tailnet: Tailnet(macs: { [] }),
        ask: { _, _, _ in .noAnswer }
      ),
      preferences: preferences,
      seams: .test(
        clock: clock,
        dial: { [dials, macs] address, _, _, key, _ in
          let (viewer, mac, _) = Link.memoryPair(viewer: .sample("iPad"), host: key ?? .sample("Nobody"))
          macs.record(mac)
          dials.record(address)
          return viewer
        },
        signals: device.signals,
        camera: camera
      )
    )
    return (controller, preferences)
  }

  // The window with its scene active and its paired Macs read.
  private func window(camera: ScanCamera = .none) async throws -> (MobileController, MobilePreferences) {
    let (controller, preferences) = try await made(camera: camera)
    controller.enter(.active)
    await eventually { controller.state.home.everyMac.count == 2 }
    return (controller, preferences)
  }

  // The window with a visit Studio let in, which the scene left `ago`, an ask for `mac` come meanwhile, and the scene
  // back.
  private func back(after ago: Duration, askingFor mac: PairedMac) async throws -> MobileController {
    let (controller, _) = try await window()
    controller.send(.main(.open(id: "Studio.local")))
    await dialled(["Studio.local"])
    try await macs.all.first?.letIn()
    await eventually { controller.stage?.visit.shown?.letIn == true }
    controller.enter(.background)
    clock.advance(by: ago)
    controller.glance(.mac(choiceID: id(mac)))
    await settle()
    #expect(dials.all == ["Studio.local"])
    controller.enter(.inactive)
    controller.enter(.active)
    return controller
  }

  // Waits for these dials, then lets what was started run on, so one dial too many shows.
  private func dialled(_ addresses: [String], sourceLocation: SourceLocation = #_sourceLocation) async {
    await eventually { dials.all.count >= addresses.count }
    await settle()
    #expect(dials.all == addresses, sourceLocation: sourceLocation)
  }

  @Test("an ask for the Mac a scene left a moment ago carries its visit on, and dials nothing of its own")
  func sameMacSoon() async throws {
    let controller = try await back(after: soon, askingFor: studio)
    let shown = try #require(controller.stage?.visit.shown)
    #expect(shown.chrome.status == ViewerWords.reconnectingState)
    #expect(!shown.ended)
    await dialled(["Studio.local", "Studio.local"])
    #expect(controller.state.front == .page)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("an ask for the Mac a scene left long ago opens it anew after the scene ended the old visit, which ends none")
  func sameMacLate() async throws {
    let controller = try await back(after: long, askingFor: studio)
    let shown = try #require(controller.stage?.visit.shown)
    #expect(shown.chrome.status == ViewerWords.connectingState)
    #expect(!shown.ended)
    #expect(shown.choiceID == id(studio))
    await dialled(["Studio.local", "Studio.local"])
    #expect(device.isFollowed)
  }

  @Test("an ask for another Mac than the one a scene left long ago opens it, and the scene's ending ends the old visit")
  func otherMacLate() async throws {
    let controller = try await back(after: long, askingFor: mini)
    let shown = try #require(controller.stage?.visit.shown)
    #expect(!shown.ended)
    #expect(shown.choiceID == id(mini))
    await dialled(["Studio.local", "Mini.local"])
    #expect(controller.state.selected == .mac("Mini.local"))
    #expect(device.isFollowed)
  }

  @Test("an ask for another Mac than the one a scene left a moment ago shows its page, and the visit carries on")
  func otherMacSoon() async throws {
    let controller = try await back(after: soon, askingFor: mini)
    let shown = try #require(controller.stage?.visit.shown)
    #expect(shown.chrome.status == ViewerWords.reconnectingState)
    #expect(!shown.ended)
    #expect(shown.choiceID == id(studio))
    await dialled(["Studio.local", "Studio.local"])
    #expect(controller.state.selected == .mac("Mini.local"))
    #expect(controller.state.front == .page)
    guard case .mac = controller.state.stage else {
      Issue.record("Mini's page doesn't show")
      return
    }
  }

  @Test("a launch with an ask never draws the home: every state with the Macs in it has the asked Mac's page in front")
  func coldStart() async throws {
    let (controller, preferences) = try await made()
    preferences.lastOpened[id(mini)] = MobileSeams.testDate
    var states: [MobileMainState] = []
    let following = follow {
      controller.state
    } apply: {
      states.append($0)
    }
    defer { following.stop() }
    controller.glance(.recent)
    #expect(dials.all.isEmpty)
    controller.enter(.active)
    await eventually { controller.stage?.visit.shown != nil }
    await settle()
    await dialled(["Mini.local"])
    let listed = states.filter { !$0.home.everyMac.isEmpty }
    #expect(!listed.isEmpty)
    for state in listed {
      #expect(state.front == .page)
      #expect(state.selected == .mac("Mini.local"))
    }
  }

  @Test("an ask wins over the Mac a scene made again would open, which is let go and opens on no later launch")
  func winsOverLeft() async throws {
    let (controller, preferences) = try await made()
    preferences.left = StageLeft(choiceID: id(studio), scale: .actual, at: MobileSeams.testDate)
    controller.glance(.mac(choiceID: id(mini)))
    controller.enter(.active)
    await eventually { controller.stage?.visit.shown != nil }
    await dialled(["Mini.local"])
    #expect(preferences.left == nil)
  }

  @Test("an ask too old by the time the Macs are read is let go, and a scene made again opens the Mac it left")
  func oldAskOnLaunch() async throws {
    let (controller, preferences) = try await made()
    preferences.left = StageLeft(choiceID: id(studio), scale: .actual, at: MobileSeams.testDate)
    controller.glance(.mac(choiceID: id(mini)))
    clock.advance(by: GlanceRule.lasting + .seconds(1))
    controller.enter(.active)
    await dialled(["Studio.local"])
  }

  @Test("a scene made again opens the Mac it left as long ago by the device's date as a visit carries on, and no later")
  func leftWithinLasting() async throws {
    let lasting = SceneRule.watching / .seconds(1)
    let leftAt = { (ago: Double) in MobileSeams.testDate.addingTimeInterval(-ago) }
    let (late, lateKept) = try await made()
    lateKept.left = StageLeft(choiceID: id(studio), scale: .actual, at: leftAt(lasting + 1))
    late.enter(.active)
    await eventually { lateKept.left == nil }
    #expect(late.stage?.visit.shown == nil)
    let (inTime, kept) = try await made()
    kept.left = StageLeft(choiceID: id(studio), scale: .actual, at: leftAt(lasting))
    inTime.enter(.active)
    await dialled(["Studio.local"])
  }

  @Test("with no ask a scene made again opens the Mac it left, as before")
  func leftOpensWithNoAsk() async throws {
    let (controller, preferences) = try await made()
    preferences.left = StageLeft(choiceID: id(studio), scale: .actual, at: MobileSeams.testDate)
    controller.enter(.active)
    await dialled(["Studio.local"])
    #expect(preferences.left == nil)
  }

  @Test("leaving the Mac a scene made again opened lands on the home, though its page was kept in front")
  func leftLandsHome() async throws {
    MobilePreferences(choices, kind: .iPhone).choice = MobileChoice(
      chosen: .mac(choiceID: id(studio)),
      front: .page
    )
    let (controller, preferences) = try await made()
    preferences.left = StageLeft(choiceID: id(studio), scale: .actual, at: MobileSeams.testDate)
    controller.enter(.active)
    await dialled(["Studio.local"])
    #expect(controller.state.front == .page)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.state.front == .list)
    #expect(controller.state.selected == .mac("Studio.local"))
  }

  @Test("a scene made again that goes away while the paired Macs are read opens the Mac it left only once it is back")
  func leftWaitsForTheScene() async throws {
    let (controller, preferences) = try await made()
    preferences.left = StageLeft(choiceID: id(studio), scale: .actual, at: MobileSeams.testDate)
    controller.enter(.active)
    controller.enter(.background)
    await eventually { controller.state.home.everyMac.count == 2 }
    #expect(controller.stage?.visit.shown == nil)
    #expect(dials.all.isEmpty)
    controller.enter(.active)
    await dialled(["Studio.local"])
  }

  @Test("an ask closes the scan sheet, Settings and Help › Gestures, so nothing stands over the Mac it opens")
  func givesWay() async throws {
    let (controller, _) = try await window(camera: .test())
    controller.send(.main(.select(.add)))
    controller.send(.scan(.open))
    await eventually { controller.state.scan != nil }
    controller.glance(.mac(choiceID: id(studio)))
    #expect(controller.state.scan == nil)
    #expect(!controller.scan.cameraRuns)
    await dialled(["Studio.local"])
    controller.send(.main(.viewer(.leave)))
    controller.send(.openSettings)
    controller.glance(.mac(choiceID: id(mini)))
    #expect(controller.state.settings == nil)
    await dialled(["Studio.local", "Mini.local"])
    controller.send(.main(.viewer(.leave)))
    controller.send(.showGestures)
    controller.glance(.mac(choiceID: id(studio)))
    #expect(controller.state.gestures == nil)
    await dialled(["Studio.local", "Mini.local", "Studio.local"])
  }

  @Test("an ask on a launch starts no look: nothing goes on the network but its dial")
  func startsNoLook() async throws {
    let (controller, _) = try await made()
    controller.glance(.mac(choiceID: id(studio)))
    controller.enter(.active)
    await eventually { controller.stage?.visit.shown != nil }
    await settle()
    #expect(looks.all.isEmpty)
    await dialled(["Studio.local"])
  }

  @Test("an ask before the scene is active dials nothing until it is")
  func waitsForScene() async throws {
    let (controller, _) = try await window()
    controller.enter(.background)
    controller.glance(.mac(choiceID: id(studio)))
    clock.advance(by: GlanceRule.lasting)
    controller.enter(.inactive)
    await settle()
    #expect(dials.all.isEmpty)
    controller.enter(.active)
    await dialled(["Studio.local"])
  }

  @Test("an ask kept while the scene stayed away longer than it lasts is let go: the scene back dials nothing")
  func letGoWhenOld() async throws {
    let (controller, _) = try await window()
    controller.enter(.background)
    controller.glance(.mac(choiceID: id(studio)))
    clock.advance(by: GlanceRule.lasting + .seconds(1))
    controller.enter(.active)
    await settle()
    #expect(dials.all.isEmpty)
    #expect(controller.glanceKept == nil)
    controller.enter(.inactive)
    controller.enter(.active)
    await settle()
    #expect(dials.all.isEmpty)
    #expect(controller.stage?.visit.shown == nil)
  }

  @Test("an ask for a Mac the last look called out of reach still dials it, as that look is stale by then")
  func dialsWhateverTheLookSaid() async throws {
    let (controller, _) = try await window()
    await eventually {
      controller.state.home.looking == nil && controller.state.home.everyMac.allSatisfy(\.summary.isDimmed)
    }
    #expect(controller.state.home.everyMac.count == 2)
    controller.glance(.mac(choiceID: id(studio)))
    await dialled(["Studio.local"])
  }

  @Test("a Mac opened by an ask lands on the home when the person leaves it, from the page the window was on too")
  func landsHome() async throws {
    let (controller, _) = try await window()
    controller.send(.main(.select(.mac("Mini.local"))))
    controller.glance(.mac(choiceID: id(studio)))
    #expect(controller.state.front == .page)
    controller.send(.main(.viewer(.leave)))
    #expect(controller.stage?.visit.shown == nil)
    #expect(controller.state.front == .list)
  }

  @Test("an ask for a Mac that isn't paired, by a stale id or a found Mac's address, dials nothing and shows the home")
  func notPaired() async throws {
    let (controller, _) = try await window()
    controller.send(.main(.select(.mac("Mini.local"))))
    controller.glance(.mac(choiceID: ListedMac.choiceID(key: .sample("Gone"))))
    #expect(controller.state.front == .list)
    controller.glance(.mac(choiceID: "Studio.local"))
    #expect(dials.all.isEmpty)
    #expect(controller.stage?.visit.shown == nil)
  }

  @Test("an ask for the Mac open here shows its visit again and dials nothing")
  func showsVisit() async throws {
    let (controller, _) = try await window()
    controller.send(.main(.open(id: "Studio.local")))
    controller.send(.goBack)
    #expect(controller.state.front == .list)
    controller.glance(.recent)
    #expect(controller.state.front == .page)
    #expect(controller.stage?.visit.shown?.ended == false)
    await dialled(["Studio.local"])
  }

  @Test("one interval to a first picture is open for each visit begun, whatever asks come meanwhile, and it ends")
  func oneInterval() async throws {
    let (controller, _) = try await window()
    let stage = try #require(controller.stage)
    controller.enter(.background)
    controller.glance(.mac(choiceID: id(mini)))
    #expect(stage.counted == nil)
    controller.enter(.active)
    await dialled(["Mini.local"])
    #expect(stage.counted != nil)
    controller.send(.goBack)
    controller.glance(.recent)
    controller.glance(.mac(choiceID: id(studio)))
    #expect(stage.counted != nil)
    controller.send(.showVisit)
    controller.send(.main(.viewer(.leave)))
    await settle()
    #expect(stage.counted == nil)
  }

  @Test("an ask is settled once: the scene active again later opens nothing more")
  func settledOnce() async throws {
    let (controller, _) = try await window()
    controller.glance(.mac(choiceID: id(studio)))
    await dialled(["Studio.local"])
    controller.send(.main(.viewer(.leave)))
    controller.enter(.inactive)
    controller.enter(.active)
    await dialled(["Studio.local"])
  }
}
