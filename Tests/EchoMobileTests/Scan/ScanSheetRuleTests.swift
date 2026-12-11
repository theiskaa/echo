import EchoLink
import EchoTestSupport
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

  @Test("putting the sheet away brings it down and stops the camera")
  func cancelled() {
    var rule = scanning
    rule.cancel()
    #expect(!rule.isUp)
    #expect(!rule.cameraRuns)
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
