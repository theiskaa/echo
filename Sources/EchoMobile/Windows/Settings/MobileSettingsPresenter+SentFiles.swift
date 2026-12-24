import EchoFront
import EchoUI

/// Files on Settings' first page on iOS: where files sent from a picker or pasted go on every Mac, a menu of two,
/// placed where the person works first, as it was before the choice, then saved in the Mac's Downloads, in Echo. Its
/// icon is blue, the colour of what goes to a Mac.
extension MobileSettingsPresenter {
  /// Files' choices, in their order.
  private static let sentFilesChoices: [SentFiles] = [.place, .save]

  /// Files' menu.
  ///
  /// - Parameter chosen: Where the person chose that sent files go.
  /// - Returns: What it draws.
  static func sentFilesMenu(_ chosen: SentFiles) -> MenuRowState {
    MenuRowState(
      title: MobileSettingsWords.sentFiles,
      choices: sentFilesChoices.map(sentFilesWord),
      chosen: sentFilesChoices.firstIndex(of: chosen) ?? .zero,
      symbol: SettingsRowSymbols.sentFiles,
      tint: .blue
    )
  }

  /// Where sent files go, as Files' choice at `place` says.
  ///
  /// - Parameter place: The choice's place.
  /// - Returns: Where they go; placed where the person works for a place it doesn't have.
  static func sentFiles(_ place: Int) -> SentFiles {
    sentFilesChoices.indices.contains(place) ? sentFilesChoices[place] : .place
  }

  // A choice's words.
  private static func sentFilesWord(_ sentFiles: SentFiles) -> String {
    switch sentFiles {
    case .place: MobileSettingsWords.sentFilesPlace
    case .save: MobileSettingsWords.sentFilesSave
    }
  }
}
