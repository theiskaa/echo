import EchoFront

/// A system picker a palette row opened, bound to the visit, the control and the display it was opened under: what is
/// picked goes only while all still hold, never to a visit opened since, nor to another display chosen since; placed,
/// only under the control it was opened under, or, opened while watching, the one take of control since, and saved,
/// while the visit holds.
nonisolated struct PickRequest: Equatable {
  /// The picker.
  let picker: FilePicker
  /// The visit it was opened for, by its opening, which stays as Echo is left for a moment with the picker up.
  let opening: Int
  /// How often the person had switched between watching and controlling as it opened.
  let switches: Int
  /// Whether the person controlled the Mac as it opened.
  let controlled: Bool
  /// Where the picture landed as it opened, so what is picked lands there or nowhere; nil while no display was drawn,
  /// when what is picked can only be saved.
  let place: DisplayPlace?

  /// The request for a picker opened now over the visit as it shows.
  ///
  /// - Parameters:
  ///   - picker: The picker.
  ///   - shown: The visit as it shows.
  ///   - place: Where the picture lands now; nil while no display is drawn.
  init(_ picker: FilePicker, over shown: VisitShown, at place: DisplayPlace?) {
    self.picker = picker
    opening = shown.opening
    switches = shown.switches
    controlled = shown.chrome.mode == .controlling
    self.place = place
  }

  /// Whether files saved may still go to the visit as it shows now: the same visit, under way, watched or controlled.
  ///
  /// - Parameter shown: The visit as it shows now; nil with none.
  /// - Returns: Whether it holds.
  func sameVisit(_ shown: VisitShown?) -> Bool {
    guard let shown, !shown.ended else {
      return false
    }
    return shown.opening == opening
  }

  /// Whether Echo may take control for files picked now: opened while watching, over the same visit, which no switch
  /// has touched since, so a Watch the person chose meanwhile is never undone.
  ///
  /// - Parameter shown: The visit as it shows now; nil with none.
  /// - Returns: Whether it may.
  func mayTake(over shown: VisitShown?) -> Bool {
    !controlled && sameVisit(shown) && shown?.switches == switches
  }

  /// Whether files placed may still go to the visit as it shows now: the same visit, under way and controlled, under
  /// the control it was opened under, or, opened while watching, the one take of control since.
  ///
  /// - Parameter shown: The visit as it shows now; nil with none.
  /// - Returns: Whether it holds.
  func holds(over shown: VisitShown?) -> Bool {
    sameVisit(shown) && shown?.switches == switches + (controlled ? 0 : 1) && shown?.chrome.mode == .controlling
  }
}
