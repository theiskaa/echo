import EchoFront

/// A system picker a palette row opened, bound to the visit, the control and the display it was opened under: what is
/// picked goes only while all still hold, never to a visit opened since, nor to another display chosen since; placed,
/// never after control was given back and taken again since the person last chose, and saved, while the visit holds.
nonisolated struct PickRequest: Equatable {
  /// The picker.
  let picker: FilePicker
  /// The visit it was opened for, by its serial.
  let serial: Int
  /// How often the person had switched between watching and controlling as it opened.
  let switches: Int
  /// Whether the person controlled the Mac as it opened, so control taken by hand meanwhile counts from then.
  let controlled: Bool
  /// Where the picture landed as it opened, so what is picked lands there or nowhere.
  let place: DisplayPlace

  /// The request for a picker opened now over the visit as it shows.
  ///
  /// - Parameters:
  ///   - picker: The picker.
  ///   - shown: The visit as it shows.
  ///   - place: Where the picture lands now.
  init(_ picker: FilePicker, over shown: VisitShown, at place: DisplayPlace) {
    self.picker = picker
    serial = shown.serial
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
    return shown.serial == serial
  }

  /// Whether files placed may still go to the visit as it shows now: the same visit, under way, controlled without a
  /// break since the person switched `switches` times.
  ///
  /// - Parameters:
  ///   - shown: The visit as it shows now; nil with none.
  ///   - switches: How often the person had switched as control began for them: as the picker opened, where they
  ///     controlled then, else as they or Echo took it since.
  /// - Returns: Whether it holds.
  func holds(over shown: VisitShown?, since switches: Int) -> Bool {
    sameVisit(shown) && shown?.switches == switches && shown?.chrome.mode == .controlling
  }
}
