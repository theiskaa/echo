import CoreGraphics
import Testing

@testable import EchoUI

struct PadCardsTests {
  // Studio's picture with the trackpad under it, the person controlling, as `change` leaves it.
  private func picture(_ change: (inout MobilePictureState) -> Void = { _ in }) -> MobilePictureState {
    var picture = MobilePictureState(shape: PreviewStates.displayShape, chrome: PreviewStates.controlling)
    picture.trackpadRoom = true
    change(&picture)
    return picture
  }

  private func pad(_ height: CGFloat) -> CGRect {
    CGRect(x: 0, y: 240, width: 386, height: height)
  }

  @Test("an upright iPhone's pad holds the stats, the notes and the files card together")
  func holdsAll() {
    let full = picture {
      $0.chrome.padStats = PreviewStates.padStats
      $0.chrome.transfer = PreviewStates.sendingOne
    }
    #expect(PadCards.on(pad(390), state: full, at: .large) == PadCards(stats: true, notes: true, files: true))
  }

  @Test("no card stands on a pad that isn't there, isn't the trackpad's or holds the lesson")
  func holdsNone() {
    #expect(PadCards.on(nil, state: picture(), at: .large) == PadCards())
    #expect(PadCards.on(pad(390), state: picture { $0.trackpadRoom = false }, at: .large) == PadCards())
    let lesson = picture { $0.lesson = PreviewStates.trackpadLessons[0] }
    #expect(PadCards.on(pad(390), state: lesson, at: .large) == PadCards())
  }

  @Test("the notes leave the pad where the stats and the files card there leave a finger no room under them")
  func notesGiveWay() {
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    let least = NoteCardLayout.leastPad
    #expect(PadCards.on(pad(least), state: picture(), at: .large).notes)
    #expect(!PadCards.on(pad(least), state: stats, at: .large).notes)
    let room = PadStatsLayout.room(brief: true)
    #expect(PadCards.on(pad(least + room), state: stats, at: .large).notes)
    // Whole, while the person watches, the stats take more.
    let watching = picture {
      $0.chrome.padStats = PreviewStates.padStats
      $0.chrome.mode = .watching
    }
    #expect(!PadCards.on(pad(least + room), state: watching, at: .large).notes)
  }
}
