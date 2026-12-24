import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct KeyRowSlideFeedTests {
  @Test("as ⌘ goes from its old place the finger that slid from there is taken, and its new place still takes one")
  func oldPlaceGoes() {
    let feed = KeyRowSlideFeed()
    let old = UUID()
    let point = CGPoint(x: 10, y: 10)
    let told = Told()
    feed.show(old, in: .row, at: CGRect(x: 0, y: 0, width: 40, height: 44)) { told.old.append($0) }
    #expect(feed.lands(at: point))
    feed.tell(.held(landing: point, now: point))
    feed.home = .rail
    feed.show(UUID(), in: .rail, at: CGRect(x: 100, y: 0, width: 40, height: 44)) { told.new.append($0) }
    feed.hide(old)
    feed.tell(.lifted(point))
    #expect(told.old == [.held(landing: point, now: point), .taken])
    #expect(told.new.isEmpty)
    #expect(feed.lands(at: CGPoint(x: 110, y: 10)))
  }

  @Test("a finger landing where ⌘ still stands once the keys left is not taken from what is under it")
  func placeLeft() {
    let feed = KeyRowSlideFeed()
    let point = CGPoint(x: 10, y: 10)
    feed.show(UUID(), in: .row, at: CGRect(x: 0, y: 0, width: 40, height: 44)) { _ in }
    #expect(feed.lands(at: point))
    feed.home = .rail
    #expect(!feed.lands(at: point))
  }
}

// What each place was told, kept by reference for the places' closures.
@MainActor
private final class Told {
  var old: [KeyRowSlideChange] = []
  var new: [KeyRowSlideChange] = []
}
