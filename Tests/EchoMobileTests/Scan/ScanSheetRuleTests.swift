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
    rule.open(camera: true)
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

  // The sheet after a read that opens a visit.
  private var waiting: ScanSheetRule {
    var rule = scanning
    rule.read(pair)
    return rule
  }

  @Test("a read that opens a visit stops the camera at once and keeps the sheet up, waiting")
  func waitsAfterRead() {
    let rule = waiting
    #expect(rule.isUp)
    #expect(rule.waits)
    #expect(!rule.cameraRuns)
    #expect(!scanning.waits)
  }

  @Test("the scan sheet stays up while a visit begun by its scan connects or waits for Allow, also before its dial")
  func staysWhileVisitWaits() {
    var rule = waiting
    rule.visit(nil)
    #expect(rule.waits)
    rule.visit(ScanVisit(scanned: true, letIn: false, ended: false))
    #expect(rule.waits)
    #expect(!rule.cameraRuns)
  }

  @Test("it closes as the Mac lets this device in")
  func closesWhenLetIn() {
    var rule = waiting
    rule.visit(ScanVisit(scanned: true, letIn: true, ended: false))
    #expect(!rule.isUp)
  }

  @Test("it closes at any ending, which shows on the page")
  func closesAtEnding() {
    var rule = waiting
    rule.visit(ScanVisit(scanned: true, letIn: false, ended: true))
    #expect(!rule.isUp)
  }

  @Test("Cancel closes it, and so does its visit going once it has shown")
  func closesWhenWithdrawn() {
    var cancelled = waiting
    cancelled.close()
    #expect(!cancelled.isUp)
    var left = waiting
    left.visit(ScanVisit(scanned: true, letIn: false, ended: false))
    left.visit(nil)
    #expect(!left.isUp)
  }

  @Test("a visit not begun by a scan never holds it up, and never brings it down while the person scans")
  func otherVisits() {
    var rule = waiting
    rule.visit(ScanVisit(scanned: false, letIn: false, ended: false))
    #expect(!rule.isUp)
    var aiming = scanning
    aiming.visit(ScanVisit(scanned: false, letIn: true, ended: false))
    #expect(aiming.cameraRuns)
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
      MobileEvent.openSettings, .deviceName, .showGestures, .customizeKeys, .keys(.lift(.customize)),
      .keys(.activate(.customize)),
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

  @Test("where the camera can't scan the sheet goes up without it, and no read counts")
  func upWithoutCamera() {
    var rule = ScanSheetRule()
    rule.scene(active: true)
    rule.open(camera: false)
    #expect(rule.isUp)
    #expect(!rule.showsCamera)
    #expect(!rule.cameraRuns)
    rule.read(pair)
    #expect(!rule.waits)
  }

  @Test("asked for another way than scanning the sheet goes up without the camera, and stays so though it can scan")
  func otherWays() {
    var rule = ScanSheetRule()
    rule.scene(active: true)
    rule.openOtherWays()
    #expect(rule.isUp)
    rule.camera(true)
    #expect(!rule.showsCamera)
    #expect(!rule.cameraRuns)
  }
}
