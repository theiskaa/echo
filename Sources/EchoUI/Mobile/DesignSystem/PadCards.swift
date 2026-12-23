import SwiftUI

/// Which of a visit's cards stand at the top of the pad under an iOS picture: the stats, the visit's notes and the
/// files card; and whether its middle says a paused picture's Mac is looked for. The one answer the picture's card and
/// the page take, so a tip the pad doesn't hold stands by the keys row, on the ground under it (``GroundCardPlace``) or
/// over it, and never in two places or none. Pure.
struct PadCards: Equatable, Sendable {
  /// Whether the stats stand there while they show, rather than on the picture.
  var stats = false
  /// Whether the visit's notes do, rather than on the picture and over the keys row.
  var notes = false
  /// Whether the files card does, rather than on the page's ground or the picture.
  var files = false
  /// Whether the pad says why a paused picture is, rather than the chip on it.
  var search = false

  /// Which cards the pad holds: none without a trackpad under the picture. The notes stand there only where the stats
  /// and the files card there now leave a finger its room under them.
  ///
  /// - Parameters:
  ///   - pad: The pad as it is drawn; nil while none is.
  ///   - state: The picture and what shows with it; nil while no visit is under way.
  ///   - size: The text's size.
  /// - Returns: The cards it holds.
  static func on(_ pad: CGRect?, state: MobilePictureState?, at size: DynamicTypeSize) -> PadCards {
    guard let pad, let state, state.trackpadRoom else {
      return PadCards()
    }
    let lesson = state.lesson != nil
    let brief = state.chrome.chosen == .controlling
    let stats = PadStatsLayout.onPad(pad, brief: brief, lesson: lesson)
    let showsStats = stats && state.chrome.padStats != nil
    let files = CornerCardLayout.onPad(
      pad,
      taken: showsStats ? PadStatsLayout.room(brief: true) : .zero,
      lesson: lesson,
      at: size
    )
    let taken = [
      showsStats ? PadStatsLayout.room(brief: brief) : .zero,
      files && state.chrome.transfer != nil ? CornerCardLayout.padRoom : .zero,
    ]
    let notes = NoteCardLayout.onPad(pad, taken: taken.reduce(.zero, +), lesson: lesson)
    let search = !lesson && pad.height - taken.reduce(.zero, +) >= PadSearchLayout.leastPad
    return PadCards(stats: stats, notes: notes, files: files, search: search)
  }
}
