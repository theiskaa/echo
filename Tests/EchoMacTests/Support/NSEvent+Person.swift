import AppKit
import Testing

extension NSEvent {
  /// `event` as this Mac's own mouse and keyboard give it: posted by no process, where one a test makes names the
  /// test's, as one AppKit makes names Echo's.
  static func byPerson(_ event: NSEvent) throws -> NSEvent {
    try changed(event) { $0.setIntegerValueField(.eventSourceUnixProcessID, value: 0) }
  }

  /// `event` changed as macOS or another program would have it.
  static func changed(_ event: NSEvent, _ change: (CGEvent) -> Void) throws -> NSEvent {
    let quartz = try #require(event.cgEvent?.copy())
    change(quartz)
    return try #require(NSEvent(cgEvent: quartz))
  }
}
