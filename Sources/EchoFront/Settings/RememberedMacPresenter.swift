import EchoLink
import EchoModel

/// A Mac this device opens as Settings lists it on every front end: in the name and icon chosen for it, with where it
/// is opened and what Forget asks. Each front end says what the row is kept by, what Forget sends and what it asks.
package enum RememberedMacPresenter {
  /// The row.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - id: What the list tells the row apart by.
  ///   - forgets: What Forget sends.
  ///   - detail: What the row says under the name: where the Mac is opened.
  ///   - looks: The names and icons shown.
  ///   - words: What Forget asks and says, from the name shown.
  /// - Returns: The row.
  package static func opened(
    _ mac: PairedMac,
    id: String,
    forgets: String,
    detail: String,
    looks: MacLooks,
    words: (String) -> (question: String, detail: String)
  ) -> RememberedMac {
    let look = looks.look(of: mac)
    let shown = look.shownName(own: mac.name)
    let forget = words(shown)
    return RememberedMac(
      id: id,
      name: shown,
      detail: detail,
      symbol: look.shownIcon(own: mac.name, device: mac.device)
        .symbol,
      forgetQuestion: forget.question,
      forgetDetail: forget.detail,
      forgetEvent: .forgetOpened(forgets)
    )
  }
}
