import SwiftUI

/// Which of a visit's cards stand at the top of the pad under an iOS picture: the stats, the visit's notes and the
/// files card; and whether its middle says a paused picture's Mac is looked for, or what the person says as they talk
/// to type. The one answer the picture's card and
/// the page take, so a tip the pad doesn't hold stands by the keys row, on the ground under it (``GroundCardPlace``) or
/// over it, and never in two places or none. Pure.
struct PadCards: Equatable, Sendable {
  /// Whether the stats stand there while they show, rather than on the picture.
  var stats = false
  /// Whether the stats there are away for now, as the pad says its lock holds a drag and is too low for both.
  var statsAway = false
  /// Whether the visit's notes do, rather than on the picture and over the keys row.
  var notes = false
  /// Whether the files card does, rather than on the page's ground or the picture.
  var files = false
  /// Whether the pad says why a paused picture is, rather than the chip on it.
  var search = false
  /// Whether what the person says as they talk to type does, straight on its face, rather than on a card over the keys
  /// row.
  var talk = false
  /// Whether a files card shows there where a note would stand over it, so it keeps the room of one the person puts
  /// away (``KeptRoom``): not while the pad says a Mac is looked for, when no note shows.
  var keepsNote = false

  /// Which cards the pad holds: none without a trackpad under the picture. The notes stand there only where the stats
  /// there now, and the files card whether or not one shows, leave a finger its room under them, so no tip moves as a
  /// files card comes or goes.
  ///
  /// - Parameters:
  ///   - pad: The pad as it is drawn; nil while none is.
  ///   - state: The picture and what shows with it; nil while no visit is under way.
  ///   - size: The text's size.
  ///   - words: How large the words are that the person says as they talk to type.
  /// - Returns: The cards it holds.
  static func on(
    _ pad: CGRect?,
    state: MobilePictureState?,
    at size: DynamicTypeSize,
    words: TalkSize = .standard
  ) -> PadCards {
    guard let pad, let state, state.trackpadRoom else {
      return PadCards()
    }
    let lesson = state.lesson != nil
    let brief = state.chrome.chosen == .controlling
    let stats = PadStatsLayout.onPad(pad, brief: brief, lesson: lesson, at: size)
    let showsStats = stats && state.chrome.padStats != nil
    let locked = state.marksPad && state.padNote != nil
    let least = PadStatsLayout.leastOverNote(zoomed: state.zoomedPad != nil, at: size)
    let statsAway = showsStats && locked && pad.height < least
    let files = CornerCardLayout.onPad(
      pad,
      taken: showsStats ? PadStatsLayout.room(brief: true, at: size) : .zero,
      lesson: lesson,
      at: size
    )
    let numbers = showsStats ? PadStatsLayout.room(brief: brief, at: size) : .zero
    let card = files ? CornerCardLayout.padRoom(at: size) : .zero
    let notes = NoteCardLayout.onPad(pad, taken: numbers + card, lesson: lesson)
    let shown = state.chrome.transfer == nil ? .zero : card
    let rest = pad.height - numbers - shown
    let search = !lesson && rest >= PadSearchLayout.leastPad
    let spoken = TalkLayout.height(lines: TalkLayout.leastLines, at: size, words: words)
    let talk = !lesson && !locked && rest >= spoken
    return PadCards(
      stats: stats,
      statsAway: statsAway,
      notes: notes,
      files: files,
      search: search,
      talk: talk,
      keepsNote: notes && shown > .zero && !(search && state.search != nil)
    )
  }
}
