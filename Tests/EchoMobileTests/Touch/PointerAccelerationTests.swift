import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct PointerAccelerationTests {
  // A 14-inch MacBook Pro's display in its points.
  private let display = CGSize(width: 1512, height: 982)
  // The stage on an upright iPhone 17 Pro and on an upright iPad Air 11-inch, as the simulators lay it out, and the
  // picture at its top at Fit.
  private let phoneStage = CGSize(width: 386, height: 700)
  private let phonePicture = CGRect(x: 0, y: 0, width: 386, height: 251)
  private let iPadStage = CGSize(width: 804, height: 1000)
  private let iPadPicture = CGRect(x: 0, y: 0, width: 804, height: 522)

  // The pad a finger moves on, under the picture.
  private var phonePad: CGFloat {
    DeckRule.frame(in: phoneStage, picture: phonePicture)?.width ?? .zero
  }

  private var iPadPad: CGFloat {
    DeckRule.frame(in: iPadStage, picture: iPadPicture)?.width ?? .zero
  }

  @Test("while the finger aims the gain stays at its least, and from crossing speed on it stays at its most")
  func ends() {
    #expect(PointerAcceleration.gain(speed: 0) == PointerAcceleration.least)
    #expect(PointerAcceleration.gain(speed: PointerAcceleration.aim) == PointerAcceleration.least)
    #expect(PointerAcceleration.gain(speed: PointerAcceleration.cross) == PointerAcceleration.most)
    #expect(PointerAcceleration.gain(speed: 5_000) == PointerAcceleration.most)
  }

  @Test("the gain rises on a curve, slowly at first and faster as the finger speeds up")
  func curve() {
    let speeds = stride(from: CGFloat(100), through: 1_200, by: 100)
      .map { PointerAcceleration.gain(speed: $0) }
    let faster = speeds.dropFirst()
    let rises = zip(faster, speeds)
      .map { $0 - $1 }
    #expect(rises.allSatisfy { $0 > 0 })
    let later = rises.dropFirst()
    let steeper = zip(later, rises)
      .allSatisfy { $0 > $1 }
    #expect(steeper)
  }

  @Test("the rooms are the pads the stage draws on an upright phone and iPad, each as wide as its picture")
  func rooms() {
    #expect(phonePad == phonePicture.width)
    #expect(iPadPad == iPadPicture.width)
  }

  @Test("one medium swipe across an upright phone's pad crosses most of the display, and a fast one twice across")
  func mediumSwipe() {
    let medium = move(phonePad, speed: 500, room: phonePad)
    let fast = move(phonePad, speed: PointerAcceleration.cross, room: phonePad)
    #expect(abs(medium / display.width - 0.915) < 0.01)
    #expect(abs(fast / display.width - 2) < 0.001)
  }

  @Test("a slow aim moves the pointer three quarters as far on the picture as the finger moved, on a phone and an iPad")
  func slowAim() {
    let phone = move(10, speed: 50, room: phonePad) * phonePicture.width / display.width
    let iPad = move(10, speed: 50, room: iPadPad) * iPadPicture.width / display.width
    #expect(abs(phone - 7.5) < 0.1)
    #expect(abs(iPad - 7.5) < 0.1)
  }

  @Test("a swipe across the pad crosses as much of the display on a phone as on an iPad")
  func sameOnEveryRoom() {
    let phone = move(phonePad, speed: 700, room: phonePad)
    let iPad = move(iPadPad, speed: 700, room: iPadPad)
    #expect(abs(phone - iPad) < 0.001)
  }

  @Test("each tracking speed goes a quarter farther than the one below it on a fast swipe, a tenth on a slow aim")
  func trackingSpeed() {
    #expect(TrackingSpeed(step: 2) == .standard)
    let slow = steps(speed: 50)
    let fast = steps(speed: PointerAcceleration.cross)
    #expect(slow.allSatisfy { abs($0 - 1.1) < 0.001 })
    #expect(fast.allSatisfy { abs($0 - 1.25) < 0.001 })
  }

  @Test("at every tracking speed a faster finger goes farther, from the slow aim to the fast swipe")
  func everySpeedRises() {
    for tracking in TrackingSpeed.allCases {
      let slow = PointerAcceleration.gain(speed: PointerAcceleration.aim, tracking: tracking)
      let fast = PointerAcceleration.gain(speed: PointerAcceleration.cross, tracking: tracking)
      #expect(fast > slow)
    }
  }

  @Test("a step past either end of Settings' slider is the end")
  func stepsKept() {
    #expect(TrackingSpeed(step: -1) == .slowest)
    #expect(TrackingSpeed(step: 9) == .fastest)
  }

  @Test("a room with no width moves the pointer nowhere")
  func noRoom() {
    #expect(move(10, speed: 50, room: 0) == 0)
  }

  // How much farther each tracking speed moves the pointer than the one below it, at a finger's speed.
  private func steps(speed: CGFloat) -> [CGFloat] {
    let moves = TrackingSpeed.allCases.map { move(10, speed: speed, room: phonePad, tracking: $0) }
    return zip(moves.dropFirst(), moves)
      .map { $0 / $1 }
  }

  // How far across, in the Mac's points, a finger's travel across moves the pointer.
  private func move(
    _ travel: CGFloat,
    speed: CGFloat,
    room: CGFloat,
    tracking: TrackingSpeed = .standard
  ) -> CGFloat {
    let finger = FingerMove(
      travel: CGPoint(x: travel, y: 0),
      speed: speed,
      time: .zero,
      display: display,
      room: room,
      tracking: tracking
    )
    return PointerAcceleration.travel(finger).x
  }
}
