#if os(iOS)
  import UIKit

  extension Pasteboard {
    // nspasteboard.org's markers for copies that shouldn't leave the device: concealed, such as a password, and
    // transient.
    private static let privateTypes = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"]

    /// The general pasteboard.
    static let live = Pasteboard(
      changeCount: { UIPasteboard.general.changeCount },
      isPrivate: { UIPasteboard.general.contains(pasteboardTypes: privateTypes) },
      text: { UIPasteboard.general.string },
      put: { UIPasteboard.general.string = $0 }
    )
  }
#else
  extension Pasteboard {
    /// Off iOS, where the stage runs only in tests, which give their own: one that holds nothing.
    static let live = Pasteboard(changeCount: { 0 }, isPrivate: { false }, text: { nil }, put: { _ in })
  }
#endif
