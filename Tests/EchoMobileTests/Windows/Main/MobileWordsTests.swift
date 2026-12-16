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

  @Test("each sentence says the iPad's words exactly, and on a Mac, which never shows them, says the same")
  func iPadWords() {
    let iPad = [
      "Echo couldn't read or make this iPad's key. Restart this iPad, then open Echo again.",
      "Your Mac will see this iPad as Maya's.",
      "Studio will see this iPad as",
      "The sheet that showed the code now asks to allow this iPad. No numbers to compare.",
      "The camera is off on this iPad.",
      "This iPad",
      "iPadOS keeps ⌘Tab and ⌘Space for itself. With ⌘. as Esc, a keyboard with no Esc key can still send it, as in "
        + "iPadOS.",
      "In Low Power Mode or Low Data Mode, the Mac's picture shows up to 30 frames a second, and in Low Power Mode "
        + "this iPad's screen sleeps sooner. A warm iPad slows the picture either way.",
      "In Low Power Mode or Low Data Mode, the Mac's picture shows up to 30 frames a second. A warm iPad slows the "
        + "picture either way.",
      "To open it again, pair again while you're near it. On Studio, forget this iPad too.",
    ]
    #expect(sentences.map { $0(.iPad) } == iPad)
    #expect(sentences.map { $0(.mac) } == iPad)
    #expect(MobileWords.scanAim(.iPad) == MobileWords.scanAim(.mac))
    #expect(
      MobileWords.scanAim(.iPad)
        == "On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this iPad at the code."
    )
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

  @Test("the window says the shared words and quotes the Mac's labels exactly")
  func sharedWords() {
    #expect(MobileWords.nearby == "On this network")
    #expect(MobileWords.takeControl == "Take Control")
    #expect(MobileWords.waitingFor("Studio") == "Waiting for Studio")
    #expect(MobileWords.connectingTo("Studio") == "Connecting to Studio…")
    #expect(
      MobileWords.scanLine
        == "On your Mac, open Echo's menu, turn on Share this Mac, choose Pair iPhone or iPad, and scan the code it shows."
    )
    #expect(
      MobileWords.scanAim(.iPad)
        == "On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this iPad at the code."
    )
    #expect(
      MobileWords.scanAim(.iPhone)
        == "On your Mac, choose Pair iPhone or iPad in Echo's menu, then point this iPhone at the code."
    )
  }
}
