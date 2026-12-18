#if os(iOS)
  import EchoLink
  import ImageIO
  import UIKit
  import UniformTypeIdentifiers

  extension Pasteboard {
    /// The general pasteboard, written only while one of Echo's scenes is on screen, or while it holds the time a
    /// paused visit was given in the background, and the device's data is open.
    ///
    /// - Parameter time: The app's background time, which the stage's system holds.
    /// - Returns: The seam over it.
    static func live(time: BackgroundTime) -> Pasteboard {
      over({ .general }, writable: { echoMayWrite(holding: time) })
    }

    // Whether Echo may write the clipboard now: while one of its scenes is on screen, beside another app or not, or a
    // paused visit still lets go of its Mac in the time the system gave it, so a copy made there just before the
    // person went to another app lands for them to paste there; and only while the device's data is open.
    @MainActor private static func echoMayWrite(holding time: BackgroundTime) -> Bool {
      UIApplication.shared.isProtectedDataAvailable
        && (time.isHeld
          || UIApplication.shared.connectedScenes.contains { scene in
            scene.activationState == .foregroundActive || scene.activationState == .foregroundInactive
          })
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

    // The picture on a pasteboard as it was copied: a photo's own HEIC or JPEG first, else the first of its types, best
    // first, that a picture is read from; made a PNG only when it holds none of those.
    @MainActor private static func picture(on board: UIPasteboard) -> Data? {
      let readable = Set(CGImageSourceCopyTypeIdentifiers() as? [String] ?? [])
      let photos = [UTType.heic, .heif, .jpeg].map(\.identifier)
      let types = board.types.filter(readable.contains)
      for type in types.filter(photos.contains) + types.filter({ !photos.contains($0) }) {
        if let bytes = board.data(forPasteboardType: type) {
          return bytes
        }
      }
      return board.image?
        .pngData()
    }
  }
#endif
