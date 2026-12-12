import CoreGraphics
import EchoFront
import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct MobileWordsTests {
  // Every sentence the window and Settings on iOS say differently for the device in hand.
  private let sentences: [(Here) -> String] = [
    { MobileWords.keyUnreadable($0) },
    { MobileWords.yourMacSees($0) },
    { MobileWords.seesAs("Studio", here: $0) },
    { MobileWords.typedHint($0, scans: false) },
    { MobileWords.typedHint($0, scans: true) },
    { MobileWords.cameraRestricted($0) },
    { MobileSettingsWords.thisDevice($0) },
    { MobileSettingsWords.repeatFootnote($0) },
    { MobileSettingsWords.hardwareFootnote($0) },
    { MobileSettingsWords.saveEnergyNote(frames: 30, sleepsSooner: true, here: $0) },
    { MobileSettingsWords.saveEnergyNote(frames: 30, sleepsSooner: false, here: $0) },
    { MobileSettingsWords.forgetDetail("Studio", here: $0) },
  ]

  @Test("every sentence that names an iPad has an iPhone's, the same but for the device and its system, never a Mac")
  func iPhoneHasItsOwn() {
    for sentence in sentences {
      let said = sentence(.iPhone)
      let iPad = sentence(.iPad)
        .replacing("iPadOS", with: "iOS")
        .replacing("iPad", with: "iPhone")
      #expect(said == iPad)
      #expect(!said.localizedCaseInsensitiveContains("this Mac"))
    }
  }

  @Test("the scan sheet says to point the device in hand at the code")
  func scanAim() {
    let (iPad, iPhone) = (MobileWords.scanAim(.iPad), MobileWords.scanAim(.iPhone))
    #expect(iPad.hasSuffix("then point this iPad at the code."))
    #expect(iPhone.hasSuffix("then point this iPhone at the code."))
  }

  @Test("the stage's value says the zoom: Fit, 100% at the Mac's own size, and the percent between")
  func stageValue() {
    let chrome = ViewerChromeState.studio(.watching)
    let status = chrome.status
    #expect(MobileWords.stageValue(chrome, zoom: .fit, fit: 0.25) == "\(status), \(chrome.fit)")
    #expect(MobileWords.stageValue(chrome, zoom: .zoomed(1), fit: 0.25) == "\(status), \(chrome.actual)")
    #expect(MobileWords.stageValue(chrome, zoom: .zoomed(0.62), fit: 0.25) == "\(status), Zoomed to 62%")
  }
}
