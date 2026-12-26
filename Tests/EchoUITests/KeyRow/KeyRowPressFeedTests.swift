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
    showLeft(slack: nil)
    feed.show(right, in: .row, at: CGRect(x: 40, y: 0, width: 40, height: 44), slack: nil) { [told] in
      told.right.append($0)
    }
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

  @Test(
    "a finger stays with the key it landed on however far it slides, told how far that is, until it lifts"
  )
  func staysWithItsKey() {
    feed.land(1, at: CGPoint(x: 10, y: 10))
    feed.move(1, to: CGPoint(x: 60, y: -200))
    feed.lift(1)
    feed.move(1, to: CGPoint(x: 70, y: -200))
    #expect(
      told.left == [
        .landed(CGPoint(x: 10, y: 10)), .moved(CGPoint(x: 60, y: -200), CGSize(width: 50, height: -210)), .lifted,
      ]
    )
    #expect(told.right.isEmpty)
  }

  @Test("a finger slid past a button's slack off a key that takes its press back is let go once, and lifts for nothing")
  func slidesOff() {
    let landing = CGPoint(x: 10, y: 10)
    let near = CGPoint(x: 10, y: 1 - KeyRowLayout.slack)
    showLeft(slack: KeyRowLayout.slack)
    feed.land(1, at: landing)
    feed.move(1, to: near)
    feed.move(1, to: CGPoint(x: 10, y: near.y - 2))
    feed.move(1, to: CGPoint(x: 10, y: near.y - 3))
    feed.lift(1)
    #expect(told.left == [.landed(landing), .moved(near, CGSize(width: 0, height: near.y - 10)), .taken])
  }

  @Test("a finger that slides back onto a key that took its press back presses it anew, and its lift counts")
  func slidesBackOn() {
    let landing = CGPoint(x: 10, y: 10)
    let back = CGPoint(x: 20, y: 20)
    showLeft(slack: KeyRowLayout.slack)
    feed.land(1, at: landing)
    feed.move(1, to: CGPoint(x: 10, y: -200))
    feed.move(1, to: back)
    feed.lift(1)
    #expect(told.left == [.landed(landing), .taken, .landed(back), .lifted])
  }

  @Test("a key a finger slid off goes down for the next finger, and tells the first, back on it, nothing more")
  func nextFingerAfterASlideOff() {
    let landing = CGPoint(x: 10, y: 10)
    let next = CGPoint(x: 20, y: 10)
    showLeft(slack: KeyRowLayout.slack)
    feed.land(1, at: landing)
    feed.move(1, to: CGPoint(x: 10, y: -200))
    feed.land(2, at: next)
    feed.move(1, to: landing)
    feed.lift(1)
    #expect(told.left == [.landed(landing), .taken, .landed(next)])
    feed.lift(2)
    #expect(told.left.last == .lifted)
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
    showLeft(slack: nil)
    feed.lift(1)
    #expect(told.left == [.landed(point), .taken])
  }

  @Test("keys that left take no finger where they still stand, and one held as they left comes up as its finger lifts")
  func keysThatLeft() {
    let point = CGPoint(x: 10, y: 10)
    feed.land(1, at: point)
    feed.home = .rail
    #expect(!feed.takes(point))
    feed.land(2, at: CGPoint(x: 50, y: 10))
    #expect(told.right.isEmpty)
    feed.lift(1)
    #expect(told.left == [.landed(point), .lifted])
    feed.home = .row
    #expect(feed.takes(point))
  }

  // The left key shows, taking its press back from a finger that slides off it, as Paste does, or not.
  private func showLeft(slack: CGFloat?) {
    feed.show(left, in: .row, at: CGRect(x: 0, y: 0, width: 40, height: 44), slack: slack) { [told] in
      told.left.append($0)
    }
  }
}

// What each key was told, kept by reference for the keys' closures.
@MainActor
private final class Told {
  var left: [KeyRowPressChange] = []
  var right: [KeyRowPressChange] = []
}
