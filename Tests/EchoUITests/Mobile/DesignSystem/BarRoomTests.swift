import SwiftUI
import Testing

@testable import EchoUI

struct BarRoomTests {
  @Test("the bar's words are measured again as a Duo's clock at its end hides, and not for a fold or a camera")
  func clock() {
    let clock = CGRect(x: 525, y: 0, width: 144, height: 82)
    let fold = CGRect(x: 0, y: 455.5, width: 669, height: 40)
    let camera = CGRect(x: 21, y: 0, width: 37, height: 58)
    let bare = BarRoom(width: 669, reserved: [])
    #expect(BarRoom(width: 669, reserved: [clock]) != bare)
    #expect(BarRoom(width: 669, reserved: [fold, camera]) == bare)
    #expect(BarRoom(width: 951, reserved: []) != bare)
  }

  @Test("the bar's words have the width up to a Duo's clock, and the whole of it once the clock hides")
  func clear() {
    let clock = CGRect(x: 525, y: 0, width: 144, height: 82)
    #expect(BarRoom(width: 669, reserved: [clock]).clear == 525)
    #expect(BarRoom(width: 669, reserved: []).clear == 669)
  }
}
