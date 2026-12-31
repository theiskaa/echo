import CoreGraphics
import EchoWire
import Foundation

/// Which window's picture the Mac is asked for next: of the windows in sight, front to back, each once every time the
/// Mac named them anew, and again where it shows at another size; one at a time, so what the Mac says to the clock
/// waits behind one at most. Pure.
nonisolated struct WindowPictureAsks {
  /// The windows as the Mac last named them, front to back.
  private(set) var windows: [UInt32] = []
  private var ask: UInt32 = 0
  // The pixels of each picture in sight, with the tile it shows in, and of each asked for since the Mac last named
  // them.
  private var inSight: [UInt32: (size: CGSize, tile: UUID)] = [:]
  private var asked: [UInt32: CGSize] = [:]
  private var waiting: UInt32?

  /// The Mac named its windows, or this device forgot them.
  ///
  /// - Parameters:
  ///   - windows: Their ids, front to back.
  ///   - ask: The ask whose answer named them. Another than before is a new list, so every picture is asked for anew
  ///     and none is waited for, as the Mac answers an ask before no more.
  mutating func named(_ windows: [UInt32], ask: UInt32) {
    self.windows = windows
    guard ask != self.ask else {
      return
    }
    self.ask = ask
    asked = [:]
    waiting = nil
  }

  /// A window came into sight, or shows at another size.
  ///
  /// - Parameters:
  ///   - window: Its id.
  ///   - size: The pixels its picture shows at; zero where it shows none.
  ///   - tile: The tile it shows in.
  mutating func sees(_ window: UInt32, _ size: CGSize, tile: UUID) {
    inSight[window] = (size, tile)
  }

  /// The tile a window was in went; the window stays in sight where another has it since.
  ///
  /// - Parameters:
  ///   - window: Its id.
  ///   - tile: The tile.
  mutating func loses(_ window: UInt32, tile: UUID) {
    if inSight[window]?.tile == tile {
      inSight[window] = nil
    }
  }

  /// The Mac answered for a window, with a picture or none.
  ///
  /// - Parameters:
  ///   - window: Its id.
  ///   - ask: The ask it was asked under.
  mutating func came(_ window: UInt32, ask: UInt32) {
    if ask == self.ask, window == waiting {
      waiting = nil
    }
  }

  /// The windows in sight, front to back.
  var seen: [UInt32] {
    windows.filter { inSight[$0] != nil }
  }

  /// What to ask the Mac for now, which counts as asked.
  ///
  /// - Returns: The window and the size of its picture; nil while one is on its way, or with none to ask for.
  mutating func next() -> WindowPictureWanted? {
    guard waiting == nil else {
      return nil
    }
    let due = seen.first { window in
      inSight[window].map { $0.size.width >= 1 && $0.size != asked[window] } ?? false
    }
    guard let due, let size = inSight[due]?.size else {
      return nil
    }
    waiting = due
    asked[due] = size
    let most = CGFloat(WindowPictureWanted.mostSide)
    return WindowPictureWanted(
      ask: ask,
      window: due,
      width: UInt16(min(size.width, most)),
      height: UInt16(min(size.height, most))
    )
  }
}
