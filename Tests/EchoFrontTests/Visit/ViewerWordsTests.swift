import EchoModel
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
}
