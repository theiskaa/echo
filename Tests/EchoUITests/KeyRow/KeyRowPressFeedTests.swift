import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct KeyRowPressFeedTests {
  // Two keys side by side, and what each was told.
  private let feed = KeyRowPressFeed()
  private let left = UUID()
  private let right = UUID()
  private let told = Told()

  init() {
    feed.show(left, at: CGRect(x: 0, y: 0, width: 40, height: 44)) { [told] in told.left.append($0) }
    feed.show(right, at: CGRect(x: 40, y: 0, width: 40, height: 44)) { [told] in told.right.append($0) }
  }

  @Test("a finger landing on a key presses it at once, and one landing beside every key is not taken")
  func landing() {
    #expect(feed.takes(CGPoint(x: 10, y: 10)))
    #expect(!feed.takes(CGPoint(x: 100, y: 10)))
    feed.land(1, at: CGPoint(x: 10, y: 10))
    feed.land(2, at: CGPoint(x: 100, y: 10))
    #expect(told.left == [.landed(CGPoint(x: 10, y: 10))])
    #expect(told.right.isEmpty)
  }

  @Test("a finger stays with the key it landed on, told how far it is from where it landed, until it lifts")
  func staysWithItsKey() {
    feed.land(1, at: CGPoint(x: 10, y: 10))
    feed.move(1, to: CGPoint(x: 60, y: -20))
    feed.lift(1)
    feed.move(1, to: CGPoint(x: 70, y: -20))
    #expect(
      told.left == [
        .landed(CGPoint(x: 10, y: 10)), .moved(CGPoint(x: 60, y: -20), CGSize(width: 50, height: -30)), .lifted,
      ]
    )
    #expect(told.right.isEmpty)
  }

  @Test("two fingers hold two keys at once, as ⌘ held while an arrow is pressed")
  func twoFingers() {
    feed.land(1, at: CGPoint(x: 10, y: 10))
    feed.land(2, at: CGPoint(x: 50, y: 10))
    feed.lift(2)
    feed.take(1)
    #expect(told.left == [.landed(CGPoint(x: 10, y: 10)), .taken])
    #expect(told.right == [.landed(CGPoint(x: 50, y: 10)), .lifted])
  }

  @Test("a second finger on a key already held is left out, so its lift never lets the key up early")
  func secondFingerOnAHeldKey() {
    feed.land(1, at: CGPoint(x: 10, y: 10))
    feed.land(2, at: CGPoint(x: 20, y: 10))
    feed.lift(2)
    #expect(told.left == [.landed(CGPoint(x: 10, y: 10))])
    feed.lift(1)
    #expect(told.left == [.landed(CGPoint(x: 10, y: 10)), .lifted])
  }

  @Test("a hidden key's press is taken, and stays taken if the key shows again before the finger lifts")
  func keyGoes() {
    let point = CGPoint(x: 10, y: 10)
    feed.land(1, at: point)
    feed.hide(left)
    #expect(told.left == [.landed(point), .taken])
    #expect(!feed.takes(point))
    feed.show(left, at: CGRect(x: 0, y: 0, width: 40, height: 44)) { [told] in told.left.append($0) }
    feed.lift(1)
    #expect(told.left == [.landed(point), .taken])
  }
}

// What each key was told, kept by reference for the keys' closures.
@MainActor
private final class Told {
  var left: [KeyRowPressChange] = []
  var right: [KeyRowPressChange] = []
}
