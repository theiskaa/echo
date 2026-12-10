import Testing

@testable import EchoMobile

struct GestureOrderTests {
  private let all = StageGesture.allCases

  @Test(
    "a one-finger tap waits for the hold, two fingers' for theirs, three fingers' for the swipe, the scroll view for the edge"
  )
  func waits() {
    let waiting = all.flatMap { gesture in
      all.filter { GestureOrder.waits(gesture, for: $0) }
        .map { [gesture, $0] }
    }
    let expected: Set<[StageGesture]> = [
      [.tap, .hold], [.pictureScroll, .edgeSwipe], [.twoFingerTap, .twoFingerHold],
      [.threeFingerTap, .threeFingerSwipe],
    ]
    #expect(Set(waiting) == expected)
  }

  @Test("among fingers only the two-finger scroll and the pinch recognize together, and a trackpad's runs beside any")
  func together() {
    let fingers = all.filter { $0 != .system }
    for gesture in fingers {
      for other in fingers where gesture != other {
        let fingersTogether = Set([gesture, other]) == [.twoFingerScroll, .pinch]
        let expected = fingersTogether || gesture == .pointerDevice || other == .pointerDevice
        #expect(GestureOrder.together(gesture, other) == expected)
        #expect(GestureOrder.together(gesture, other) == GestureOrder.together(other, gesture))
      }
    }
  }

  @Test("the system's own gestures recognize beside every one of the stage's, wait for none, and are always on")
  func system() {
    for gesture in all {
      #expect(GestureOrder.together(.system, gesture))
      #expect(!GestureOrder.waits(.system, for: gesture))
      #expect(!GestureOrder.waits(gesture, for: .system))
    }
    #expect(GestureOrder.isOn(.system, controlling: false, mode: .touch))
  }

  @Test("no gesture waits for one it recognizes with, for one that waits for it, or for one of another finger count")
  func consistent() {
    for gesture in all {
      for other in all where GestureOrder.waits(gesture, for: other) {
        #expect(!GestureOrder.together(gesture, other))
        #expect(!GestureOrder.waits(other, for: gesture))
        #expect(gesture.fingers == other.fingers)
      }
    }
  }

  @Test("the pinch takes exactly two fingers, and the Mac trackpad's system gestures three")
  func fingers() {
    #expect(StageGesture.pinch.fingers == 2)
    #expect(StageGesture.threeFingerTap.fingers == 3)
    #expect(StageGesture.threeFingerSwipe.fingers == 3)
    #expect(StageGesture.pointerDevice.fingers == nil)
  }

  @Test("the edge swipe and Trackpad mode's pointer move are never on together")
  func modes() {
    for mode in [TouchMode.touch, .trackpad] {
      for controlling in [true, false] {
        let edge = GestureOrder.isOn(.edgeSwipe, controlling: controlling, mode: mode)
        let move = GestureOrder.isOn(.pointerMove, controlling: controlling, mode: mode)
        #expect(!(edge && move))
      }
    }
    #expect(GestureOrder.isOn(.edgeSwipe, controlling: true, mode: .touch))
    #expect(GestureOrder.isOn(.pointerMove, controlling: true, mode: .trackpad))
    #expect(!GestureOrder.isOn(.pictureScroll, controlling: true, mode: .trackpad))
  }

  @Test("while watching only the tap, the pinch, the picture's own pan, a trackpad's and the system's gestures are on")
  func watching() {
    for mode in [TouchMode.touch, .trackpad] {
      let on = all.filter { GestureOrder.isOn($0, controlling: false, mode: mode) }
      #expect(Set(on) == [.tap, .pinch, .pictureScroll, .pointerDevice, .system])
    }
  }
}
