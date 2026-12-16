import CoreGraphics
import Testing

@testable import EchoMobile

struct RoomyRoomTests {
  @Test("a room is roomy from a shorter side of 600 points, either way up, and not under it")
  func line() {
    #expect(RoomyRoom.holds(CGSize(width: 600, height: 900)))
    #expect(RoomyRoom.holds(CGSize(width: 900, height: 600)))
    #expect(!RoomyRoom.holds(CGSize(width: 599, height: 900)))
    #expect(!RoomyRoom.holds(CGSize(width: 900, height: 599)))
  }

  @Test("every iPad's full window and the open Duo are roomy, and no phone nor the folded Duo is")
  func devices() {
    #expect(RoomyRoom.holds(CGSize(width: 744, height: 1133)))
    #expect(RoomyRoom.holds(CGSize(width: 951, height: 669)))
    #expect(!RoomyRoom.holds(CGSize(width: 440, height: 956)))
    #expect(!RoomyRoom.holds(CGSize(width: 466, height: 1000)))
  }
}
