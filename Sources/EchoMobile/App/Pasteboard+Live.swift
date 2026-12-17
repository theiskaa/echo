#if os(iOS)
  import EchoLink
  import UIKit
  import UniformTypeIdentifiers

  extension Pasteboard {
    /// The general pasteboard, written only while one of Echo's scenes is on screen and the device's data is open.
    static let live = over({ .general }, writable: { echoMayWrite })

    // Whether Echo may write the clipboard now: while one of its scenes is on screen, beside another app or not, and
    // the device's data is open.
    @MainActor private static var echoMayWrite: Bool {
      UIApplication.shared.isProtectedDataAvailable
        && UIApplication.shared.connectedScenes.contains { scene in
          scene.activationState == .foregroundActive || scene.activationState == .foregroundInactive
        }
    }

    /// How what comes from the other Mac is written: on this device alone, never on to its other devices, as it came
    /// from a Mac that has it already.
    static let writing: [UIPasteboard.OptionsKey: Any] = [.localOnly: true]

    /// One of the system's pasteboards: the general one for the app, and one of its own for a test.
    ///
    /// - Parameters:
    ///   - board: Gives the pasteboard, and is asked at each read and write: one that makes a pasteboard gives a new
    ///     one each time.
    ///   - writable: Whether Echo may write it now; always, unless said.
    /// - Returns: The seam over it.
    static func over(
      _ board: @escaping @Sendable () -> UIPasteboard,
      writable: @escaping @MainActor @Sendable () -> Bool = { true }
    ) -> Pasteboard {
      Pasteboard(
        changeCount: { board().changeCount },
        // Any of its items marked: a copy of several holds a marker on the item it marks, not on the first alone.
        isPrivate: {
          board()
            .contains(pasteboardTypes: ClipboardMarkers.privateCopy, inItemSet: nil)
        },
        hasText: { board().hasStrings },
        items: { board().numberOfItems },
        text: { board().string },
        put: { text in
          board()
            .setItems([[UTType.utf8PlainText.identifier: text]], options: writing)
        },
        hasPicture: { board().hasImages },
        putPicture: { png in
          let pasteboard = board()
          let count = pasteboard.changeCount
          pasteboard.setItems([[UTType.png.identifier: png]], options: writing)
          return pasteboard.changeCount != count
        },
        writable: writable,
        types: {
          board()
            .types(forItemSet: nil) ?? []
        },
        picture: { picture(on: board()) },
        handed: {
          board().itemProviders
            .map(HandedItem.live)
        }
      )
    }

    // The picture on a pasteboard as PNG: as it was copied when it is one; else made from the picture on it.
    @MainActor private static func picture(on board: UIPasteboard) -> Data? {
      if let png = board.data(forPasteboardType: UTType.png.identifier) {
        return png
      }
      return board.image?
        .pngData()
    }
  }
#endif
