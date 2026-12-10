#if os(iOS)
  import UIKit

  extension MobileClipboard {
    // nspasteboard.org's markers for copies that shouldn't leave the device: concealed, such as a password, and
    // transient.
    private static let privateTypes = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"]

    /// The general pasteboard.
    static func live() -> MobileClipboard {
      let general = UIPasteboard.general
      return MobileClipboard(
        changeCount: { general.changeCount },
        isPrivate: { general.contains(pasteboardTypes: privateTypes) },
        read: { general.string },
        put: { general.string = $0 }
      )
    }
  }
#else
  extension MobileClipboard {
    /// Off iOS, where the stage runs only in tests, a clipboard that holds nothing and keeps nothing.
    static func live() -> MobileClipboard {
      MobileClipboard(changeCount: { 0 }, isPrivate: { false }, read: { nil }, put: { _ in })
    }
  }
#endif
