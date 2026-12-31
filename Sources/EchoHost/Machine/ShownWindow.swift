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

  // The least of a window's width and height that shows for it to be in view, in points. Not measured: far more than
  // the point or so a window manager leaves of the windows it parks at a display's corner, as AeroSpace does with those
  // of its other workspaces, and less than any window is used at.
  private static let least: CGFloat = 40
  // How far its frame may differ between the window server and Accessibility, in points. Not measured: they round
  // apart. Windows at one place, as two that fill the display, are told apart by title.
  private static let sameFrame: CGFloat = 1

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

  /// Which of its app's windows, as Accessibility names them, it is: of those at its place the one with its title, else
  /// the shortest title that goes on from it, as a browser adds its own name there, else the only one at its place. One
  /// that doesn't say where it is may be there, so none is taken for this one in its stead.
  ///
  /// - Parameter windows: Each of the app's windows' title and frame; nil where it doesn't say.
  /// - Returns: Its index; nil when it is none of them, or can't be told from another.
  func match(among windows: [(title: String?, frame: CGRect?)]) -> Int? {
    let here = windows.indices.filter { windows[$0].frame.map(isAt) ?? true }
    return here.first { windows[$0].title == title }
      ?? here.filter { windows[$0].title?.hasPrefix(title) ?? false }
      .min { windows[$0].title?.count ?? .zero < windows[$1].title?.count ?? .zero }
      ?? (here.count == 1 ? here.first : nil)
  }

  /// Whether it came to the front of the Mac.
  ///
  /// - Parameters:
  ///   - listed: The windows on screen, front to back.
  ///   - itself: Whether it was raised itself, and not its app alone, whose front window may be another.
  /// - Returns: Whether it did.
  func leads(_ listed: [ShownWindow], itself: Bool) -> Bool {
    itself ? listed.first?.number == number : listed.first?.owner == owner
  }

  // Whether it stands at a frame, in global points from the top left, but for a rounding's worth.
  private func isAt(_ frame: CGRect) -> Bool {
    abs(frame.minX - bounds.minX) <= Self.sameFrame && abs(frame.minY - bounds.minY) <= Self.sameFrame
      && abs(frame.width - bounds.width) <= Self.sameFrame && abs(frame.height - bounds.height) <= Self.sameFrame
  }

  /// Whether enough of it shows on a display to be seen, and not only the sliver of one parked out of the way.
  ///
  /// - Parameter displays: Each display and where it is, in global points.
  /// - Returns: Whether it does.
  func isInView(among displays: [ShownDisplay]) -> Bool {
    displays.contains { display in
      let part = display.bounds.intersection(bounds)
      return !part.isNull && part.width >= min(Self.least, bounds.width)
        && part.height >= min(Self.least, bounds.height)
    }
  }

  /// The display most of it is on, and where it is there.
  ///
  /// - Parameter displays: Each display and where it is, in global points.
  /// - Returns: The display and the window's part of it; nil when it is on none.
  func place(among displays: [ShownDisplay]) -> (display: UInt32, region: Region)? {
    let shares = displays.map { display in
      let part = display.bounds.intersection(bounds)
      return (display: display, area: part.isNull ? 0 : part.width * part.height)
    }
    let most = shares.filter { $0.area > 0 }
      .max { $0.area < $1.area }?.display
    return most.flatMap { display in
      Region(covering: bounds, on: display.bounds)
        .map { (display.id, $0) }
    }
  }
}
