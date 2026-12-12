import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct ScanSheetRuleTests {
  private let pair = ScanRead.pair(.sample(for: .sample("Studio")))

  private var scanning: ScanSheetRule {
    var rule = ScanSheetRule()
    rule.scene(active: true)
    rule.scan()
    return rule
  }

  @Test("the sheet is down until the person scans, and up from then")
  func goesUp() {
    #expect(!ScanSheetRule().isUp)
    #expect(scanning.isUp)
  }

  @Test(
    "a read that isn't a code to act on leaves the sheet up and the camera running",
    arguments: [ScanRead.notEcho, .newer]
  )
  func staysUp(_ read: ScanRead) {
    var rule = scanning
    rule.read(read)
    #expect(rule.isUp)
    #expect(rule.cameraRuns)
  }

  @Test("a read that opens a visit brings the sheet down and stops the camera at once")
  func comesDown() {
    var rule = scanning
    rule.read(pair)
    #expect(!rule.isUp)
    #expect(!rule.cameraRuns)
  }

  @Test("a read while the sheet is down never brings it up")
  func lateRead() {
    var rule = ScanSheetRule()
    rule.scene(active: true)
    rule.read(.notEcho)
    #expect(!rule.isUp)
  }

  @Test("closing the sheet brings it down and stops the camera")
  func closed() {
    var rule = scanning
    rule.close()
    #expect(!rule.isUp)
    #expect(!rule.cameraRuns)
  }

  @Test("a code read while the scene isn't active leaves the sheet up, as that read counts for nothing")
  func readWhileInactive() {
    var rule = scanning
    rule.scene(active: false)
    rule.read(pair)
    #expect(rule.isUp)
  }

  @Test(
    "the sheet gives way to what opens Settings or Help's gestures",
    arguments: [
      MobileEvent.openSettings, .showGestures, .customizeKeys, .keys(.lift(.customize)), .keys(.activate(.customize)),
    ]
  )
  func givesWay(to event: MobileEvent) {
    #expect(ScanSheetRule.givesWay(to: event))
  }

  @Test(
    "the sheet stays for what opens no sheet",
    arguments: [MobileEvent.scan(.open), .typed("studio"), .main(.lookAgain), .openSystemSettings, .closeSettings]
  )
  func stays(for event: MobileEvent) {
    #expect(!ScanSheetRule.givesWay(to: event))
  }

  @Test("the camera stops as the scene stops being active, the sheet still up, and runs again as it comes back")
  func sceneLeaves() {
    var rule = scanning
    rule.scene(active: false)
    #expect(rule.isUp)
    #expect(!rule.cameraRuns)
    rule.scene(active: true)
    #expect(rule.cameraRuns)
  }
}
