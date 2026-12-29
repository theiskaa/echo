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
    #expect(
      PadCards.on(pad(390), state: full, at: .large)
        == PadCards(stats: true, notes: true, files: true, search: true, talk: true, keepsNote: true)
    )
  }

  @Test("a folded iPhone Duo's low pad holds the files card alone, and under the stats once no keys row takes its foot")
  func holdsFilesOnALowPad() {
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    // Under a MacBook's screen, over the keys row and without it.
    #expect(PadCards.on(pad(203), state: picture(), at: .large).files)
    #expect(!PadCards.on(pad(203), state: stats, at: .large).files)
    #expect(PadCards.on(pad(259), state: stats, at: .large).files)
    // The stats close up to their numbers for it while the person watches too, so Take Control moves it nowhere.
    let watching = picture {
      $0.chrome.padStats = PreviewStates.padStats
      $0.chrome.mode = .watching
    }
    #expect(PadCards.on(pad(259), state: watching, at: .large).files)
  }

  @Test("the stats' numbers stay on an iPhone's pad as Echo's keyboard shortens it, where the whole card goes")
  func numbersStay() {
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    // Between a MacBook's screen and the keys over the keyboard, and 393 points across under a 16:10 display.
    #expect(PadCards.on(pad(116), state: stats, at: .large).stats)
    #expect(PadCards.on(pad(103), state: stats, at: .large).stats)
    let watching = picture {
      $0.chrome.padStats = PreviewStates.padStats
      $0.chrome.mode = .watching
    }
    #expect(!PadCards.on(pad(116), state: watching, at: .large).stats)
  }

  @Test("on a pad too low for both the stats' numbers make way for the lock's words, and don't go to the picture")
  func numbersMakeWay() {
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    var locked = stats
    locked.padNote = "Dragging · Tap to drop"
    #expect(!PadCards.on(pad(116), state: stats, at: .large).statsAway)
    #expect(PadCards.on(pad(116), state: locked, at: .large) == PadCards(stats: true, statsAway: true))
    // Under a 16:9 display there is room for both, but not once zoomed, when the map's buttons stand at the pad's foot.
    #expect(!PadCards.on(pad(149), state: locked, at: .large).statsAway)
    locked.zoomedPad = ZoomedPad(display: PreviewStates.displayShape, zoom: 2)
    #expect(PadCards.on(pad(149), state: locked, at: .large).statsAway)
  }

  @Test("in larger text the stats' numbers need a taller pad, and make way for the lock's words on a taller one")
  func largerText() {
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    #expect(!PadCards.on(pad(107), state: stats, at: .xxLarge).stats)
    var locked = stats
    locked.padNote = "Dragging · Tap to drop"
    #expect(PadCards.on(pad(123), state: locked, at: .xxxLarge) == PadCards(stats: true, statsAway: true))
  }

  @Test("no card stands on a pad that isn't there, isn't the trackpad's or holds the lesson")
  func holdsNone() {
    #expect(PadCards.on(nil, state: picture(), at: .large) == PadCards())
    #expect(PadCards.on(pad(390), state: picture { $0.trackpadRoom = false }, at: .large) == PadCards())
    let lesson = picture { $0.lesson = PreviewStates.trackpadLessons[0] }
    #expect(PadCards.on(pad(390), state: lesson, at: .large) == PadCards())
  }

  @Test("the pad says a Mac is looked for only where the cards on it leave the words their room")
  func searchGivesWay() {
    let least = PadSearchLayout.leastPad
    #expect(PadCards.on(pad(least), state: picture(), at: .large).search)
    #expect(!PadCards.on(pad(least - 1), state: picture(), at: .large).search)
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    let room = PadStatsLayout.room(brief: true, at: .large)
    #expect(PadCards.on(pad(least + room), state: stats, at: .large).search)
    #expect(!PadCards.on(pad(least + room - 1), state: stats, at: .large).search)
    // A pause leaves the stats as they stood: control comes back with the picture.
    let paused = picture {
      $0.chrome.padStats = PreviewStates.padStats
      $0.chrome.mode = .watching
      $0.chrome.controlReturns = true
    }
    #expect(PadCards.on(pad(least + room), state: paused, at: .large).search)
    #expect(
      !PadCards.on(pad(least), state: picture { $0.lesson = PreviewStates.trackpadLessons[0] }, at: .large).search
    )
  }

  @Test("the pad holds what the person says only with room for two lines under its cards, and no drag locked on it")
  func talkGivesWay() {
    let least = TalkLayout.height(lines: TalkLayout.leastLines, at: .large)
    #expect(PadCards.on(pad(least), state: picture(), at: .large).talk)
    #expect(!PadCards.on(pad(least - 1), state: picture(), at: .large).talk)
    #expect(!PadCards.on(pad(least), state: picture(), at: .xxxLarge).talk)
    #expect(!PadCards.on(pad(least), state: picture(), at: .large, words: .largest).talk)
    #expect(PadCards.on(pad(least), state: picture(), at: .large, words: .smallest).talk)
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    let room = PadStatsLayout.room(brief: true, at: .large)
    #expect(PadCards.on(pad(least + room), state: stats, at: .large).talk)
    #expect(!PadCards.on(pad(least + room - 1), state: stats, at: .large).talk)
    #expect(!PadCards.on(pad(390), state: picture { $0.padNote = "Dragging" }, at: .large).talk)
  }

  @Test("no note moves off the pad or back as a files card comes or goes")
  func notesStay() {
    let sending = picture { $0.chrome.transfer = PreviewStates.sendingOne }
    for height in stride(from: NoteCardLayout.leastPad, to: 390, by: 1) {
      #expect(
        PadCards.on(pad(height), state: picture(), at: .large).notes
          == PadCards.on(pad(height), state: sending, at: .large).notes
      )
    }
  }

  @Test("a note put away leaves its room only over a files card that shows, and none while the Mac is looked for")
  func keepsNote() {
    let sending = picture { $0.chrome.transfer = PreviewStates.sendingOne }
    #expect(PadCards.on(pad(390), state: sending, at: .large).keepsNote)
    #expect(!PadCards.on(pad(390), state: picture(), at: .large).keepsNote)
    var searching = sending
    searching.search = PreviewStates.padSearch(lasts: false)
    #expect(!PadCards.on(pad(390), state: searching, at: .large).keepsNote)
  }

  @Test("the notes leave the pad where the stats and a files card there leave a finger no room under them")
  func notesGiveWay() {
    let stats = picture { $0.chrome.padStats = PreviewStates.padStats }
    let least = NoteCardLayout.leastPad + CornerCardLayout.padRoom
    #expect(PadCards.on(pad(least), state: picture(), at: .large).notes)
    #expect(!PadCards.on(pad(least), state: stats, at: .large).notes)
    let room = PadStatsLayout.room(brief: true, at: .large)
    #expect(PadCards.on(pad(least + room), state: stats, at: .large).notes)
    // Whole, while the person watches, the stats take more.
    let watching = picture {
      $0.chrome.padStats = PreviewStates.padStats
      $0.chrome.mode = .watching
    }
    #expect(!PadCards.on(pad(least + room), state: watching, at: .large).notes)
  }
}
