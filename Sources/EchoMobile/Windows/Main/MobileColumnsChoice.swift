import EchoFront
import EchoUI

/// What the system's sidebar button, or the system laying the two out, last made of the list of Macs and the page
/// while the window has room for both, with the visit whose picture had the window then. A visit's picture has the
/// whole window, so the list is away while one has it and beside the page while none does, as while the person stepped
/// aside from it to another page (``VisitShown/isSteppedAside(_:chosen:visited:in:hasPaired:)``). What was made holds
/// while the same visit has the window, or while none has it if none had it then: the list brought back over a visit
/// goes as a picture takes the window afresh, as the Mac's sidebar over its card does, and the list put away beside a
/// page stays away while no visit has the window.
nonisolated struct MobileColumnsChoice: Equatable {
  /// What was made of the two.
  var made = MobileColumns.both
  /// The opening of the visit whose picture had the window when it was made, which stays as Echo is left for a moment;
  /// nil when none had it.
  var onStage: Int?

  /// The opening of a visit while its picture has the window. Under a page of the introduction, which covers both the
  /// list and the page, a visit has it before its picture comes, so no list slides off the picture as that page goes.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows, if one does.
  ///   - steppedAside: Whether the person stepped aside from it, so a page they chose has the window in its place.
  ///   - introducing: Whether a page of the introduction is over the window.
  /// - Returns: Its opening while its picture has the window; nil otherwise.
  static func onStage(_ visit: VisitShown?, steppedAside: Bool, introducing: Bool) -> Int? {
    guard let visit, visit.onStage || introducing, !steppedAside else {
      return nil
    }
    return visit.opening
  }

  /// What shows of the two.
  ///
  /// - Parameter onStage: The opening of the visit whose picture has the window now; nil when none has it.
  /// - Returns: The list and the page, or the page alone.
  func columns(onStage: Int?) -> MobileColumns {
    if self.onStage == onStage {
      return made
    }
    return onStage == nil ? .both : .page
  }

  /// The visit starts again, as Try Again or Pair Again… starts it, under the same opening: what was made over its
  /// picture goes, so its next picture takes the window as a new visit's does.
  mutating func visitStartsAgain() {
    if onStage != nil {
      self = MobileColumnsChoice()
    }
  }
}
