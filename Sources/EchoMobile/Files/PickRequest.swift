import EchoFront

/// A system picker a palette row opened, bound to the visit, the control and the display it was opened under: what is
/// picked goes only while all still hold, never to a visit opened since, nor after control was given back and taken
/// again, nor to another display chosen since.
nonisolated struct PickRequest: Equatable {
  /// The picker.
  let picker: FilePicker
  /// The visit it was opened for, by its serial.
  let serial: Int
  /// How often the person had switched between watching and controlling as it opened.
  let switches: Int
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
    self.place = place
  }

  /// Whether what is picked may still go to the visit as it shows now: the same visit, under way, controlled since the
  /// picker opened without a break.
  ///
  /// - Parameter shown: The visit as it shows now; nil with none.
  /// - Returns: Whether it holds.
  func holds(over shown: VisitShown?) -> Bool {
    guard let shown, !shown.ended else {
      return false
    }
    return shown.serial == serial && shown.switches == switches && shown.chrome.mode == .controlling
  }
}
