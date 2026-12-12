#if os(iOS)
  import UIKit

  extension Pasteboard {
    // nspasteboard.org's markers for copies that shouldn't leave the device: concealed, such as a password, and
    // transient.
    private static let privateTypes = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"]

    /// The general pasteboard.
    static let live = over(.general)

    /// One of the system's pasteboards: the general one for the app, and one of its own for a test.
    ///
    /// - Parameter board: The pasteboard, asked for at each read and write.
    /// - Returns: The seam over it.
    static func over(_ board: @autoclosure @escaping @Sendable () -> UIPasteboard) -> Pasteboard {
      Pasteboard(
        changeCount: { board().changeCount },
        isPrivate: {
          board()
            .contains(pasteboardTypes: privateTypes)
        },
        hasText: { board().hasStrings },
        text: { board().string },
        put: { board().string = $0 }
      )
    }
  }
#endif
