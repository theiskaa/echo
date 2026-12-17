import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct TouchModeDefaultTests {
  // A 14-inch MacBook Pro's display, in pixels.
  private let display = CGSize(width: 3024, height: 1964)
  // An iPad Air 13-inch's full window, sideways and upright, in points.
  private let sideways = PictureRoom(whole: CGSize(width: 1366, height: 954))
  private let upright = PictureRoom(whole: CGSize(width: 1024, height: 1296))
  // An iPad mini's full window upright, with the keys row under the picture.
  private let miniUpright = PictureRoom(whole: CGSize(width: 728, height: 1050), row: 52)
  // A Mac display too tall for the pad under its picture in an upright iPad's window.
  private let tall = CGSize(width: 1000, height: 1600)
  // An upright phone's window, and the same phone held sideways.
  private let phone = PictureRoom(whole: CGSize(width: 386, height: 700))
  private let phoneSideways = PictureRoom(whole: CGSize(width: 830, height: 330))

  @Test("an iPad window held sideways opens in Trackpad, the picture the pad, whatever the Mac's screen")
  func iPadSideways() {
    var rule = TouchModeDefault()
    var tallMac = TouchModeDefault()
    #expect(rule.mode(room: sideways, display: display, picked: nil, preferred: nil) == .trackpad)
    #expect(tallMac.mode(room: sideways, display: tall, picked: nil, preferred: nil) == .trackpad)
  }

  @Test("an iPad window held upright opens in Trackpad, the pad under the picture, on every iPad")
  func iPadUpright() {
    var large = TouchModeDefault()
    var mini = TouchModeDefault()
    #expect(large.mode(room: upright, display: display, picked: nil, preferred: nil) == .trackpad)
    #expect(mini.mode(room: miniUpright, display: display, picked: nil, preferred: nil) == .trackpad)
  }

  @Test("an upright window with no room for the pad under the picture points as its size says")
  func uprightWithoutRoom() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: upright, display: tall, picked: nil, preferred: nil) == .touch)
  }

  @Test("a roomy upright window waits for the display's shape before it says, and a narrow or sideways one doesn't")
  func uprightWaitsForTheDisplay() {
    var rule = TouchModeDefault()
    var narrow = TouchModeDefault()
    #expect(rule.mode(room: upright, display: nil, picked: nil, preferred: nil) == nil)
    #expect(rule.mode(room: sideways, display: nil, picked: nil, preferred: nil) == .trackpad)
    #expect(rule.mode(room: upright, display: display, picked: nil, preferred: nil) == .trackpad)
    #expect(narrow.mode(room: phone, display: nil, picked: nil, preferred: nil) == .trackpad)
  }

  @Test("an upright room with no room for the pad opens in Touch from a shorter side of 600 points, Trackpad under it")
  func roomyFromSixHundred() {
    var roomy = TouchModeDefault()
    var short = TouchModeDefault()
    let atLine = PictureRoom(whole: CGSize(width: 600, height: 900))
    let underLine = PictureRoom(whole: CGSize(width: 599, height: 900))
    #expect(roomy.mode(room: atLine, display: tall, picked: nil, preferred: nil) == .touch)
    #expect(short.mode(room: underLine, display: tall, picked: nil, preferred: nil) == .trackpad)
  }

  @Test("a sideways room opens in Trackpad whatever its size")
  func sidewaysAnySize() {
    var rule = TouchModeDefault()
    for size in [CGSize(width: 900, height: 600), CGSize(width: 1376, height: 960), CGSize(width: 500, height: 320)] {
      #expect(rule.mode(room: PictureRoom(whole: size), display: display, picked: nil, preferred: nil) == .trackpad)
    }
  }

  @Test("a phone opens in Trackpad either way up")
  func phoneEitherWay() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: phone, display: display, picked: nil, preferred: nil) == .trackpad)
    #expect(rule.mode(room: phoneSideways, display: display, picked: nil, preferred: nil) == .trackpad)
  }

  @Test(
    "turning an iPad whose upright room has no room for the pad switches the way, and turning it back brings it back"
  )
  func turnSwitches() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: upright, display: tall, picked: nil, preferred: nil) == .touch)
    #expect(rule.mode(room: sideways, display: tall, picked: nil, preferred: nil) == .trackpad)
    #expect(rule.mode(room: upright, display: tall, picked: nil, preferred: nil) == .touch)
  }

  @Test("what a way up said stays for the visit as the window's size or the keys row changes, until the device turns")
  func keptWhileTheSameWayUp() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: upright, display: tall, picked: nil, preferred: nil) == .touch)
    let small = PictureRoom(whole: CGSize(width: 320, height: 500))
    #expect(rule.mode(room: small, display: tall, picked: nil, preferred: nil) == .touch)
    let crowded = PictureRoom(whole: CGSize(width: 1024, height: 1100), row: 400)
    #expect(rule.mode(room: crowded, display: display, picked: nil, preferred: nil) == .touch)
    #expect(rule.mode(room: sideways, display: tall, picked: nil, preferred: nil) == .trackpad)
    #expect(rule.mode(room: upright, display: display, picked: nil, preferred: nil) == .touch)
  }

  @Test("a Mac the person set to Trackpad or Touch points that way whichever way up")
  func picked() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: sideways, display: display, picked: .trackpad, preferred: nil) == .trackpad)
    #expect(rule.mode(room: upright, display: display, picked: .touch, preferred: nil) == .touch)
    #expect(rule.mode(room: upright, display: nil, picked: .touch, preferred: nil) == .touch)
  }

  @Test("a Mac with no pick points as Settings says, whichever way up")
  func preferred() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: upright, display: display, picked: nil, preferred: .touch) == .touch)
    #expect(rule.mode(room: sideways, display: display, picked: nil, preferred: .trackpad) == .trackpad)
    #expect(rule.mode(room: phone, display: display, picked: nil, preferred: .touch) == .touch)
  }

  @Test("the person's pick for a Mac wins over the way Settings says for every Mac")
  func pickWins() {
    var rule = TouchModeDefault()
    #expect(rule.mode(room: upright, display: display, picked: .touch, preferred: .trackpad) == .touch)
  }
}
