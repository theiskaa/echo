import CoreGraphics
import Testing

@testable import EchoUI

struct KeptRoomTests {
  private let note = PreviewStates.pasteTip.note

  @Test("a files card keeps the room of a note the person puts away until it goes, and the next card keeps none")
  func putAway() {
    var kept = KeptRoom()
    kept.putAway(84)
    kept.follow(note: nil, files: true)
    #expect(kept.over(note: nil, files: true) == 84)
    kept.follow(note: nil, files: false)
    kept.follow(note: nil, files: true)
    #expect(kept.over(note: nil, files: true) == nil)
  }

  @Test("a note that goes by itself leaves a files card no room, not even that of one put away before it")
  func byItself() {
    var kept = KeptRoom()
    kept.putAway(84)
    kept.follow(note: nil, files: true)
    #expect(kept.over(note: note, files: true) == nil)
    kept.follow(note: note, files: true)
    kept.follow(note: nil, files: true)
    #expect(kept.over(note: nil, files: true) == nil)
  }
}
