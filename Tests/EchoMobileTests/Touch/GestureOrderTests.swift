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

  @Test(
    "fingers' gestures of different counts recognize together, so none fails another, and of one count only the scroll and the pinch"
  )
  func together() {
    let fingers = all.filter { $0.fingers != nil }
    for gesture in fingers {
      for other in fingers where gesture != other {
        let sameCountTogether = Set([gesture, other]) == [.twoFingerScroll, .pinch]
        let expected = gesture.fingers != other.fingers || sameCountTogether
        #expect(GestureOrder.together(gesture, other) == expected)
        #expect(GestureOrder.together(gesture, other) == GestureOrder.together(other, gesture))
      }
    }
  }

  @Test("a trackpad's or mouse's gesture runs beside every finger's")
  func pointerDevice() {
    for gesture in all {
      #expect(GestureOrder.together(.pointerDevice, gesture))
      #expect(GestureOrder.together(gesture, .pointerDevice))
    }
  }

  @Test("the system's own gestures are never held up by the stage's")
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

  @Test("while watching only the taps, the pinch, the picture's own pan, a trackpad's and the system's gestures are on")
  func watching() {
    for mode in [TouchMode.touch, .trackpad] {
      let on = all.filter { GestureOrder.isOn($0, controlling: false, mode: mode) }
      #expect(Set(on) == [.tap, .doubleTap, .pinch, .pictureScroll, .pointerDevice, .system])
    }
  }

  @Test("the pinch and the double tap reach beside the picture in every mode, a tap only in Trackpad mode")
  func beside() {
    for (controlling, mode) in [(false, TouchMode.touch), (true, .touch), (true, .trackpad)] {
      #expect(GestureOrder.reachesBeside(.pinch, controlling: controlling, mode: mode))
      #expect(GestureOrder.reachesBeside(.doubleTap, controlling: controlling, mode: mode))
    }
    #expect(GestureOrder.reachesBeside(.tap, controlling: true, mode: .trackpad))
    #expect(!GestureOrder.reachesBeside(.tap, controlling: true, mode: .touch))
    #expect(!GestureOrder.reachesBeside(.tap, controlling: false, mode: .trackpad))
  }

  @Test("watching, the hint waits for the double tap, and controlling nothing waits for it")
  func doubleTapWaits() {
    #expect(GestureOrder.waits(.tap, for: .doubleTap, controlling: false))
    #expect(!GestureOrder.waits(.tap, for: .doubleTap, controlling: true))
    #expect(GestureOrder.isOn(.doubleTap, controlling: false, mode: .touch))
    #expect(!GestureOrder.isOn(.doubleTap, controlling: true, mode: .touch))
  }
}
