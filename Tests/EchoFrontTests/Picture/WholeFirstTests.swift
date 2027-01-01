import CoreGraphics
import EchoModel
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct WholeFirstTests {
  private let fit = CGSize(width: 1158, height: 752)
  private let whole = Viewport(display: 1, width: 1158, height: 752)

  @Test("all of the display is asked for, as large as at Fit, until a picture of it is drawn, then the part")
  func wholeThenPart() throws {
    let part = try part()
    var rule = WholeFirst()
    #expect(rule.viewport(part, fit: fit) == whole)
    rule.drew(part.region)
    #expect(rule.viewport(part, fit: fit) == whole)
    rule.drew(nil)
    #expect(rule.viewport(part, fit: fit) == part)
    rule.startOver()
    #expect(rule.viewport(part, fit: fit) == whole)
  }

  @Test(
    "a picture drawn before or behind a message, as of a locked Mac, never lies under the parts after it",
    arguments: [true, false]
  )
  func nothingBehindAMessageCounts(beganLocked: Bool) throws {
    let part = try part()
    var rule = WholeFirst()
    if !beganLocked {
      let came = rule.follows(chrome(), drawsWhole: true)
      #expect(!came)
      rule.drew(nil)
    }
    let locks = rule.follows(chrome(locked: true), drawsWhole: true)
    #expect(locks && rule.isHidden)
    rule.drew(nil)
    #expect(rule.viewport(part, fit: fit) == whole)
    let unlocks = rule.follows(chrome(), drawsWhole: false)
    #expect(unlocks && !rule.isHidden)
    #expect(rule.viewport(part, fit: fit) == whole)
    rule.drew(nil)
    #expect(rule.viewport(part, fit: fit) == part)
  }

  @Test("pictures of all of the display that go on being drawn count, as no first one of them is told again")
  func goesOnWithTheWhole() throws {
    let part = try part()
    var rule = WholeFirst()
    rule.startOver(drawsWhole: true)
    #expect(rule.viewport(part, fit: fit) == part)
    _ = rule.follows(chrome(locked: true), drawsWhole: true)
    rule.startOver(drawsWhole: true)
    #expect(rule.viewport(part, fit: fit) == whole)
    _ = rule.follows(chrome(), drawsWhole: true)
    #expect(rule.viewport(part, fit: fit) == part)
  }

  // A visit's chrome, its picture drawn, or the lock's words in its place.
  private func chrome(locked: Bool = false) -> ViewerChromeState {
    var watching = Watching(name: "Studio")
    watching.display = DisplayInfo.retina(id: 1, name: "", width: 1728, height: 1117)
    watching.pictureShown = true
    watching.locked = locked
    return ChromeFacts.chrome(.connected(watching))
  }

  private func part() throws -> Viewport {
    let region = try #require(Region(x: 20_000, y: 10_000, width: 17_000, height: 40_000))
    return Viewport(display: 1, width: 1206, height: 1800, region: region)
  }
}
