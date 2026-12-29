import CoreGraphics
import EchoWire
import Foundation

/// A window on this Mac's screen that a viewer can be told of by name. Pure.
struct ShownWindow: Equatable, Sendable {
  /// Its number.
  var number: UInt32
  /// The process that owns it.
  var owner: pid_t
  /// Its title.
  var title: String
  /// Where it is, in global points from the top left.
  var bounds: CGRect

  /// Reads one from the window server's list; nil for one that is no app's own window, has no title, draws nothing, or
  /// whose app lets nothing show it.
  ///
  /// - Parameter info: What the list says of the window.
  init?(_ info: [String: Any]) {
    guard (info[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
      (info[kCGWindowSharingState as String] as? NSNumber)?.intValue != 0,
      (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1 > 0,
      let title = info[kCGWindowName as String] as? String, !title.isEmpty,
      let number = (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value,
      let owner = (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value,
      let bounds = (info[kCGWindowBounds as String] as? NSDictionary)
        .flatMap({ CGRect(dictionaryRepresentation: $0 as CFDictionary) })
    else {
      return nil
    }
    self.number = number
    self.owner = owner
    self.title = title
    self.bounds = bounds
  }

  /// The windows on screen now, front to back.
  ///
  /// - Returns: The windows.
  static func listed() -> [ShownWindow] {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
    return list.compactMap(ShownWindow.init)
  }

  /// The display most of it is on.
  ///
  /// - Parameter displays: Each display and where it is, in global points.
  /// - Returns: The display; nil when it is on none.
  func display(among displays: [(id: UInt32, bounds: CGRect)]) -> UInt32? {
    let shares = displays.map { display in
      let part = display.bounds.intersection(bounds)
      return (id: display.id, area: part.isNull ? 0 : part.width * part.height)
    }
    return shares.filter { $0.area > 0 }
      .max { $0.area < $1.area }?.id
  }
}
