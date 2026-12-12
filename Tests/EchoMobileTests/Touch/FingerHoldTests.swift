import Testing

@testable import EchoMobile

struct FingerHoldTests {
  @Test("a finger on a control over the picture cuts the gestures under way once and holds them off till all lift")
  func asideHolds() {
    var hold = FingerHold()
    #expect(hold.takes(watches: false))
    let began = hold.landedAside()
    let again = hold.landedAside()
    #expect(began)
    #expect(!again)
    #expect(!hold.takes(watches: false))
    #expect(hold.takes(watches: true))
    hold.lifted()
    #expect(hold.takes(watches: false))
  }

  @Test("control starting with a finger down holds the gestures off, so a touch begun while watching never clicks")
  func controlWithFingerDownHolds() {
    var hold = FingerHold()
    hold.controlChanged(fingersDown: true)
    #expect(!hold.takes(watches: false))
    hold.lifted()
    #expect(hold.takes(watches: false))
  }

  @Test("control starting with no finger down holds nothing back for the next touch")
  func controlWithNoFingerHoldsNothing() {
    var hold = FingerHold()
    hold.controlChanged(fingersDown: false)
    #expect(hold.takes(watches: false))
  }
}
