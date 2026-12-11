import CoreGraphics
import Testing

@testable import EchoUI

struct TrackpadTipLayoutTests {
  @Test("on an upright phone at Fit the card stands in the room under the picture")
  func underThePicture() {
    let room = CGSize(width: 386, height: 700)
    let picture = CGRect(x: 0, y: 0, width: 386, height: 241)
    guard case .room(let frame) = TrackpadTipLayout.place(in: room, picture: picture) else {
      Issue.record("no room")
      return
    }
    #expect(frame.minY >= picture.maxY)
    #expect(frame.maxY <= room.height)
    #expect(!frame.intersects(picture))
  }

  @Test("sideways with space beside the picture it stands there, and with none it is a note over the picture")
  func besideOrNote() {
    let wide = CGSize(width: 1000, height: 400)
    let fitted = CGRect(x: 0, y: 0, width: 640, height: 400)
    guard case .room(let frame) = TrackpadTipLayout.place(in: wide, picture: fitted) else {
      Issue.record("no room")
      return
    }
    #expect(frame.minX >= fitted.maxX)
    let phone = CGSize(width: 830, height: 380)
    let centred = CGRect(x: 111, y: 0, width: 608, height: 380)
    #expect(TrackpadTipLayout.place(in: phone, picture: centred) == .note)
  }

  @Test("wherever it stands in the room it covers neither the picture nor what stands on a keyboard")
  func neverOverThePicture() {
    for height in stride(from: 100 as CGFloat, through: 900, by: 50) {
      for cover in [nil, 0, 300, 600, 900] as [CGFloat?] {
        let room = CGSize(width: 400, height: 900)
        let picture = CGRect(x: 0, y: 0, width: 400, height: height)
        if case .room(let frame) = TrackpadTipLayout.place(in: room, picture: picture, cover: cover) {
          #expect(!frame.intersects(picture))
          #expect(frame.maxY <= cover ?? room.height)
        }
      }
    }
  }

  @Test("with a keyboard up it stands above it where the room still has space, and is a note where it has none")
  func keyboardUp() {
    let room = CGSize(width: 386, height: 700)
    let picture = CGRect(x: 0, y: 0, width: 386, height: 241)
    guard case .room(let frame) = TrackpadTipLayout.place(in: room, picture: picture, cover: 450) else {
      Issue.record("no room")
      return
    }
    #expect(frame.maxY <= 450)
    #expect(TrackpadTipLayout.place(in: room, picture: picture, cover: 360) == .note)
  }
}
