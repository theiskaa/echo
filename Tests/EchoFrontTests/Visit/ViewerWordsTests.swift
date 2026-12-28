import CoreGraphics
import EchoModel
import EchoTestSupport
import Testing

@testable import EchoFront

struct ViewerWordsTests {
  @Test("the viewer's waiting title, its connecting line and what it says of a Mac it can't reach")
  func words() {
    #expect(ViewerWords.waitingTitle("Studio") == "Waiting for Studio")
    #expect(ViewerWords.connecting("Studio") == "Connecting to Studio")
    let share = "Share this Mac".unbroken
    #expect(ViewerWords.cantReachBody("Studio") == "Make sure Studio is awake, with Echo open and \(share) on.")
  }

  @Test("the picture's value says the zoom as the hint does, and past Fit where the middle of what shows stands")
  @MainActor
  func pictureValue() {
    let chrome = ChromeFacts.chrome(.connected(.sample()))
    let status = chrome.status
    let middle = CGPoint(x: 0.25, y: 0.6)
    let atFit = ViewerWords.pictureValue(chrome, zoom: .fit, fit: 0.25, middle: middle)
    #expect(atFit == "\(status), \(ViewerWords.fit)")
    let actual = ViewerWords.pictureValue(chrome, zoom: .zoomed(1), fit: 0.25, middle: middle)
    #expect(actual == "\(status), \(ViewerWords.actualSizeHint), showing 25% across, 60% down")
    let zoomed = ViewerWords.pictureValue(chrome, zoom: .zoomed(0.79), fit: 0.25)
    #expect(zoomed == "\(status), \(ViewerWords.zoomHint(0.79, fit: 0.25))")
  }
}
