import EchoUI
import Foundation

/// The visit the stage left as the scene went to the background: which Mac, at Fit or 100%, and when. The preferences
/// keep it, as iOS may end Echo in the background and a scene made again within ``ReturnRule/lasting`` dials that Mac
/// at once, at the same scale.
nonisolated struct StageLeft: Equatable {
  /// The Mac visited, by its choice id.
  var choiceID: String
  /// Fit, or 100%.
  var scale: ViewerScale
  /// When the visit left.
  var at: Date
}

nonisolated extension StageLeft: RawRepresentable {
  /// The visit as it is kept: the time it left in seconds since 2001, the scale, then the Mac, as
  /// "786000000.5 fit studio.local".
  var rawValue: String {
    [String(at.timeIntervalSinceReferenceDate), scale == .fit ? "fit" : "actual", choiceID].joined(separator: " ")
  }

  /// A visit as it was kept.
  ///
  /// - Parameter rawValue: The visit as it was kept; nil when it is not one.
  init?(rawValue: String) {
    let words = rawValue.split(separator: " ", maxSplits: 2)
      .map(String.init)
    guard let first = words.first, let seconds = TimeInterval(first) else {
      return nil
    }
    let rest = words.dropFirst()
    guard let kept = rest.first, let choiceID = rest.dropFirst().first, !choiceID.isEmpty else {
      return nil
    }
    switch kept {
    case "fit":
      scale = .fit
    case "actual":
      scale = .actual
    default:
      return nil
    }
    at = Date(timeIntervalSinceReferenceDate: seconds)
    self.choiceID = choiceID
  }
}
