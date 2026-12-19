import EchoLink
import Testing

@testable import EchoFront

struct FirstPictureTests {
  @Test("the line gives the whole time and the gap that ends at each mark, in milliseconds, and the gaps add up to it")
  func gaps() {
    var picture = FirstPicture(asked: .milliseconds(60), listRead: .milliseconds(48))
    picture.dialled(over: .wifi)
    picture.pass(.letIn, at: .milliseconds(9))
    picture.pass(.streamStarted, at: .milliseconds(419))
    picture.pass(.pictureDrawn, at: .milliseconds(580))
    #expect(picture.line == "First picture in 640 ms over Wi-Fi: list 12, dial 48, let in 9, started 410, drawn 161")
  }

  @Test("a mark never passed leaves its gap out, and the next gap runs from the mark before it")
  func missing() {
    var picture = FirstPicture(asked: .milliseconds(20))
    picture.dialled(over: .wifi)
    picture.pass(.letIn, at: .milliseconds(50))
    picture.pass(.pictureDrawn, at: .milliseconds(400))
    #expect(picture.line == "First picture in 420 ms over Wi-Fi: dial 20, let in 50, drawn 350")
  }

  @Test("there is no line until the picture drew")
  func notDrawn() {
    var picture = FirstPicture()
    picture.pass(.letIn, at: .milliseconds(50))
    picture.pass(.streamStarted, at: .milliseconds(300))
    #expect(picture.line == nil)
    #expect(!picture.isDrawn)
  }

  @Test("a mark counts the first time it is passed, so a session after a drop moves none")
  func once() {
    var picture = FirstPicture()
    picture.pass(.letIn, at: .milliseconds(50))
    picture.pass(.letIn, at: .milliseconds(900))
    picture.pass(.pictureDrawn, at: .milliseconds(1000))
    #expect(picture.line == "First picture in 1000 ms over unknown: let in 50, drawn 950")
  }

  @Test("a visit carried on says so")
  func carriedOn() {
    var picture = FirstPicture(carriedOn: true)
    picture.dialled(over: .wifi)
    picture.pass(.letIn, at: .milliseconds(40))
    picture.pass(.pictureDrawn, at: .milliseconds(300))
    #expect(picture.line == "First picture in 300 ms over Wi-Fi, carried on: let in 40, drawn 260")
  }

  @Test(
    "the line names what the dial went over, so a run over a cable or a tunnel is told from one over Wi-Fi",
    arguments: [
      (LinkInterface.wifi, "Wi-Fi"), (.cellular, "cellular"), (.wired, "wired"), (.other, "other"), (nil, "unknown"),
    ]
  )
  func interface(_ interface: LinkInterface?, named: String) {
    var picture = FirstPicture()
    picture.dialled(over: interface)
    picture.pass(.pictureDrawn, at: .milliseconds(5))
    #expect(picture.line == "First picture in 5 ms over \(named): drawn 5")
  }
}
