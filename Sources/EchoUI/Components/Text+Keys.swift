import SwiftUI

extension Text {
  /// A command's keys as a Mac's menu writes them, such as "⌘⇥", with Tab drawn as the keys row draws it: the font's
  /// own ⇥ is half as large as the signs beside it.
  ///
  /// - Parameter keys: The keys.
  init(keys: String) {
    let parts = keys.split(separator: "⇥", omittingEmptySubsequences: false)
      .map(String.init)
    self = parts.dropFirst()
      .reduce(Text(verbatim: parts.first ?? "")) { drawn, part in
        Text("\(drawn)\(Image(systemName: KeyRowSymbols.tab))\(part)")
      }
  }
}
