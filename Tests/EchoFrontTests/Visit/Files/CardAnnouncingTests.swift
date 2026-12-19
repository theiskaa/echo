import EchoModel
import Testing

@testable import EchoFront

/// What VoiceOver reads of the files card: once for each transfer or offer, as the person can see it.
struct CardAnnouncingTests {
  private let copied = CornerCardState(line: "Copied from work to this iPhone's clipboard.", mark: .done)
  private let going = CornerCardState(line: "Getting a picture from work", mark: .going)

  @Test("a card redrawn with the same words of the same fetch is read once")
  func redrawsReadOnce() {
    var announcing = CardAnnouncing()
    let first = announcing.next(copied, of: .fetch(1), seen: true)
    let again = announcing.next(copied, of: .fetch(1), seen: true)
    #expect(first == copied.line)
    #expect(again == nil)
  }

  @Test("the same words for the next fetch are read again")
  func sameWordsNextOne() {
    var announcing = CardAnnouncing()
    _ = announcing.next(copied, of: .fetch(1), seen: true)
    let next = announcing.next(copied, of: .fetch(2), seen: true)
    #expect(next == copied.line)
  }

  @Test("words said while the card is hidden are read as it comes into sight, and not before")
  func hiddenThenSeen() {
    var announcing = CardAnnouncing()
    let hidden = announcing.next(copied, of: .fetch(1), seen: false)
    let seen = announcing.next(copied, of: .fetch(1), seen: true)
    #expect(hidden == nil)
    #expect(seen == copied.line)
  }

  @Test("a card covered as it moved on reads only what it says once uncovered")
  func coveredReadsLatest() {
    var announcing = CardAnnouncing()
    let offered = CornerCardState(line: "Bring report.pdf here?", action: "Bring", mark: .offered)
    let whileCovered = announcing.next(offered, of: .fetch(1), seen: false)
    let uncovered = announcing.next(copied, of: .fetch(1), seen: true)
    #expect(whileCovered == nil)
    #expect(uncovered == copied.line)
  }

  @Test("a card while its transfer still goes is read not at all")
  func goingReadsNothing() {
    var announcing = CardAnnouncing()
    let read = announcing.next(going, of: .fetch(1), seen: true)
    #expect(read == nil)
  }
}
