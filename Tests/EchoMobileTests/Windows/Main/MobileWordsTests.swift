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
    { MobileWords.yourMacSees("Maya's", here: $0) },
    { MobileWords.seesAs("Studio", here: $0) },
    { MobileWords.sheetAsks($0) },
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

  @Test("the stage's value says the zoom as the hint does, and past Fit where the view's middle stands")
  func stageValue() {
    let chrome = ViewerChromeState.studio(.watching)
    let status = chrome.status
    let middle = CGPoint(x: 0.25, y: 0.6)
    #expect(MobileWords.stageValue(chrome, zoom: .fit, fit: 0.25, middle: middle) == "\(status), \(chrome.fit)")
    let actual = MobileWords.stageValue(chrome, zoom: .zoomed(1), fit: 0.25, middle: middle)
    #expect(actual == "\(status), \(MobileWords.actualSize), showing 25% across, 60% down")
    let times = ZoomHint.figure(0.79, fit: 0.25, fitName: chrome.fit, actualName: MobileWords.actualSize)
    let zoomed = MobileWords.stageValue(chrome, zoom: .zoomed(0.79), fit: 0.25)
    #expect(zoomed.hasSuffix(", \(times)"))
  }
}
