import CoreGraphics
import Testing

@testable import EchoUI

struct NoteStandTests {
  // A room as tall as a phone's under the bar, the figure's room with its gap, and the words of connecting and of how
  // it ended.
  private let room: CGFloat = 700
  private let figure = ViewerLayout.noteFigure + MainLayout.connectingGap
  private let connecting: CGFloat = 80
  private let ended: CGFloat = 170

  @Test("connecting and how it ended stand in one place: the figure and the words start at the same height")
  func samePlace() {
    let first = NoteStand.place(room: room, figure: figure, words: connecting)
    let then = NoteStand.place(room: room, figure: figure, words: ended)
    #expect(first.top == then.top)
    #expect(first.height == then.height)
  }

  @Test("the words start in the middle of the room, above a page's lift")
  func wordsInTheMiddle() {
    let stand = NoteStand.place(room: room, figure: figure, words: connecting)
    #expect(stand.top + figure == (room - ViewerLayout.noteLift) / 2)
    #expect(stand.height == room)
  }

  @Test("a note whose foot wouldn't fit rises only as far as brings its foot into the room")
  func risesToFit() {
    let words: CGFloat = 500
    let stand = NoteStand.place(room: room, figure: figure, words: words)
    #expect(stand.top + figure + words == room)
    #expect(stand.height == room)
  }

  @Test("what stands at the page's foot moves nothing over it, until the words would reach it")
  func footMovesNothing() {
    let foot: CGFloat = 80
    let bare = NoteStand.place(room: room, figure: figure, words: connecting)
    let footed = NoteStand.place(room: room, figure: figure, words: connecting, foot: foot)
    #expect(footed == bare)
    let words: CGFloat = 420
    let reached = NoteStand.place(room: room, figure: figure, words: words, foot: foot)
    #expect(reached.top + figure + words + foot == room)
    #expect(reached.height == room)
  }

  @Test("a note taller than its room starts at the top and is as tall as it is, so it scrolls")
  func tallerScrolls() {
    let words: CGFloat = 900
    let stand = NoteStand.place(room: room, figure: figure, words: words)
    #expect(stand.top == 0)
    #expect(stand.height == figure + words)
  }
}
