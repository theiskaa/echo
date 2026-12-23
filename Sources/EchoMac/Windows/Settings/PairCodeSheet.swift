import AppKit
import SwiftUI

/// The window of the sheet that pairs an iPhone or iPad, as AppKit has it over Settings or the main window: SwiftUI
/// brings the sheet up and takes it away, so its window is only ever looked up.
struct PairCodeSheet {
  /// The number of the window of the sheet up now; nil with no sheet up.
  var attached: () -> Int?
  /// Asks the capture paths that still honour it to leave the sheet up now out.
  var conceal: () -> Void
  /// Where the press AppKit is handling came from, on the sheet up now; nil with no sheet up.
  var pressOrigin: () -> PressOrigin?
  /// Says a line to whoever listens rather than looks.
  var announce: (String) -> Void
  /// Calls back when the sheet up now has ended; what it returns stops waiting for that.
  var whenEnded: (_ ended: @escaping @MainActor () -> Void) -> () -> Void

  /// The sheet over `window`.
  ///
  /// - Parameter window: The window the sheet shows over.
  /// - Returns: The sheet as AppKit has it there.
  static func over(_ window: NSWindow) -> PairCodeSheet {
    PairCodeSheet(
      attached: { window.attachedSheet?.windowNumber },
      conceal: { window.attachedSheet?.sharingType = .none },
      pressOrigin: { window.attachedSheet.map { PressOrigin.now(in: $0) } },
      announce: {
        AccessibilityNotification.Announcement($0)
          .post()
      },
      whenEnded: { ended in
        let observer = NotificationCenter.default.addObserver(
          forName: NSWindow.didEndSheetNotification,
          object: window,
          queue: .main
        ) { _ in
          MainActor.assumeIsolated { ended() }
        }
        return { NotificationCenter.default.removeObserver(observer) }
      }
    )
  }
}
