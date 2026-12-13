#if os(iOS)
  import UIKit

  extension Pasteboard {
    // nspasteboard.org's markers for copies that shouldn't leave the device: concealed, such as a password, and
    // transient.
    private static let privateTypes = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"]

    /// The general pasteboard.
    static let live = over { .general }

    /// One of the system's pasteboards: the general one for the app, and one of its own for a test.
    ///
    /// - Parameter board: Gives the pasteboard, and is asked at each read and write: one that makes a pasteboard
    ///   gives a new one each time.
    /// - Returns: The seam over it.
    static func over(_ board: @escaping @Sendable () -> UIPasteboard) -> Pasteboard {
      Pasteboard(
        changeCount: { board().changeCount },
        isPrivate: {
          board()
            .contains(pasteboardTypes: privateTypes)
        },
        hasText: { board().hasStrings },
        items: { board().numberOfItems },
        text: { board().string },
        put: { board().string = $0 }
      )
    }
  }
#endif
