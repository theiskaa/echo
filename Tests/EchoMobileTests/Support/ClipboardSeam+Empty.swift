import EchoFront

@testable import EchoMobile

extension ClipboardSeam {
  /// An input's clipboard over one that holds nothing and keeps nothing.
  @MainActor static var empty: ClipboardSeam {
    let clipboard = MobileClipboard(.empty)
    return clipboard.reader()
  }
}
