import CoreGraphics
import Testing

@testable import EchoMobile

struct PointerAccelerationTests {
  // A 14-inch MacBook Pro's display in its points, in an upright phone's room and an iPad Air's.
  private let display = CGSize(width: 1512, height: 982)
  private let phoneRoom: CGFloat = 402
  private let iPadRoom: CGFloat = 820
  // The picture's width at Fit in the phone's room.
  private let phonePicture: CGFloat = 386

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
      .map(PointerAcceleration.gain(speed:))
    let faster = speeds.dropFirst()
    let rises = zip(faster, speeds)
      .map { $0 - $1 }
    #expect(rises.allSatisfy { $0 > 0 })
    let later = rises.dropFirst()
    let steeper = zip(later, rises)
      .allSatisfy { $0 > $1 }
    #expect(steeper)
  }

  @Test("one medium swipe across an upright phone's room crosses about four fifths of the display")
  func mediumSwipe() {
    let swipe = move(phoneRoom, speed: 500, room: phoneRoom)
    #expect(abs(swipe / display.width - 0.87) < 0.01)
  }

  @Test("a slow aim on an upright phone moves the pointer about two thirds as far on the picture as the finger moved")
  func slowAim() {
    let aim = move(10, speed: 50, room: phoneRoom)
    let onPicture = aim * phonePicture / display.width
    #expect(abs(onPicture - 6.7) < 0.1)
  }

  @Test("a swipe across the room crosses as much of the display on a phone as on an iPad")
  func sameOnEveryRoom() {
    let phone = move(phoneRoom, speed: 700, room: phoneRoom)
    let iPad = move(iPadRoom, speed: 700, room: iPadRoom)
    #expect(abs(phone - iPad) < 0.001)
  }

  @Test("each tracking speed goes a quarter farther than the one below it, the middle at the standard")
  func trackingSpeed() {
    let standard = move(10, speed: 50, room: phoneRoom)
    let factors = TrackingSpeed.allCases.map { move(10, speed: 50, room: phoneRoom, tracking: $0) / standard }
    #expect(TrackingSpeed(step: 2) == .standard)
    let above = factors.dropFirst()
    let quarters = zip(above, factors)
      .allSatisfy { abs($0 / $1 - 1.25) < 0.001 }
    #expect(quarters)
    #expect(abs(factors[2] - 1) < 0.001)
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
