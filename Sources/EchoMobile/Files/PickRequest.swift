import EchoFront

/// A system picker a palette row opened, bound to the visit and the control it was opened under: what is picked goes
/// only while both still hold, never to a visit opened since, nor after control was given back and taken again.
nonisolated struct PickRequest: Equatable {
  /// The picker.
  let picker: FilePicker
  /// The visit it was opened for, by its serial.
  let serial: Int
  /// How often the person had switched between watching and controlling as it opened.
  let switches: Int

  /// The request for a picker opened now over the visit as it shows.
  ///
  /// - Parameters:
  ///   - picker: The picker.
  ///   - shown: The visit as it shows.
  init(_ picker: FilePicker, over shown: VisitShown) {
    self.picker = picker
    serial = shown.serial
    switches = shown.switches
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
