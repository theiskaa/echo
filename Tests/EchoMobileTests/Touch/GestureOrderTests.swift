import Testing

@testable import EchoMobile

struct GestureOrderTests {
  private let all = StageGesture.allCases

  @Test(
    "controlling, one finger's tap waits for the hold, two's for theirs, three's for the swipe, the scroll view and the slide for the edge, two fingers' pan of the picture for their swipe"
  )
  func waits() {
    let waiting = all.flatMap { gesture in
      all.filter { GestureOrder.waits(gesture, for: $0, controlling: true) }
        .map { [gesture, $0] }
    }
    let expected: Set<[StageGesture]> = [
      [.tap, .hold], [.pictureScroll, .edgeSwipe], [.slide, .edgeSwipe], [.twoFingerTap, .twoFingerHold],
      [.picturePan, .twoFingerScroll], [.threeFingerTap, .threeFingerSwipe],
    ]
    #expect(Set(waiting) == expected)
  }

  @Test(
    "fingers' gestures of different counts recognize together, so none fails another, and of one count only the scroll or the picture's pan and the pinch"
  )
  func together() {
    let fingers = all.filter { $0.fingers != nil }
    for gesture in fingers {
      for other in fingers where gesture != other {
        let pair = Set([gesture, other])
        let sameCountTogether = pair == [.twoFingerScroll, .pinch] || pair == [.picturePan, .pinch]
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
      for controlling in [true, false] {
        #expect(!GestureOrder.waits(.system, for: gesture, controlling: controlling))
        #expect(!GestureOrder.waits(gesture, for: .system, controlling: controlling))
      }
    }
    #expect(GestureOrder.isOn(.system, controlling: false, mode: .touch))
  }

  @Test("no gesture waits for one it recognizes with, for one that waits for it, or for one of another finger count")
  func consistent() {
    for controlling in [true, false] {
      for gesture in all {
        for other in all where GestureOrder.waits(gesture, for: other, controlling: controlling) {
          #expect(!GestureOrder.together(gesture, other))
          #expect(!GestureOrder.waits(other, for: gesture, controlling: controlling))
          #expect(gesture.fingers == other.fingers)
        }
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

  @Test("controlling in Touch mode one finger slides and two pan the picture, and neither is on in Trackpad mode")
  func touchModel() {
    for gesture in [StageGesture.slide, .picturePan] {
      #expect(GestureOrder.isOn(gesture, controlling: true, mode: .touch))
      #expect(!GestureOrder.isOn(gesture, controlling: true, mode: .trackpad))
      #expect(!GestureOrder.isOn(gesture, controlling: false, mode: .touch))
    }
    #expect(!GestureOrder.isOn(.pictureScroll, controlling: true, mode: .touch))
    #expect(StageGesture.slide.fingers == 1)
    #expect(StageGesture.picturePan.fingers == 2)
  }

  @Test("two fingers scroll the Mac only in Trackpad mode")
  func twoFingersScroll() {
    #expect(GestureOrder.twoFingersScroll(.trackpad))
    #expect(!GestureOrder.twoFingersScroll(.touch))
  }

  @Test("a hold waits half a second in Touch mode, as its ring fills, and as long as a key's hold in Trackpad mode")
  func holdTimes() {
    #expect(StageGesture.holdTime(.touch) == .milliseconds(500))
    #expect(StageGesture.holdTime(.trackpad) == StageGesture.holdTime)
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

  @Test("on the zoom's controls only the watch takes a finger, and nothing of the stage's takes a Pencil or a pointer")
  func aside() {
    #expect(GestureOrder.takesAside(watches: true, direct: true))
    #expect(!GestureOrder.takesAside(watches: false, direct: true))
    #expect(!GestureOrder.takesAside(watches: false, direct: false))
    #expect(!GestureOrder.takesAside(watches: true, direct: false))
  }

  @Test("watching, the hint waits for the double tap, and controlling nothing waits for it")
  func doubleTapWaits() {
    #expect(GestureOrder.waits(.tap, for: .doubleTap, controlling: false))
    #expect(!GestureOrder.waits(.tap, for: .doubleTap, controlling: true))
    #expect(GestureOrder.isOn(.doubleTap, controlling: false, mode: .touch))
    #expect(!GestureOrder.isOn(.doubleTap, controlling: true, mode: .touch))
  }
}
