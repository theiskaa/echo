import EchoFront
import EchoUI

/// Full Screen in Settings on iOS: what each side brings, when it goes away, what moves the picture and whether Macs
/// open in it, each menu listing its choices in their own order, so a choice's place is that of its case.
extension MobileSettingsPresenter {
  /// The page.
  ///
  /// - Parameter choice: Full screen as the person has it.
  /// - Returns: What it draws.
  static func fullScreen(_ choice: FullScreenChoice) -> MobileFullScreenSettingsState {
    MobileFullScreenSettingsState(
      sidesTitle: FullScreenSettingsWords.sides,
      right: menu(FullScreenSettingsWords.right, choice.trailing) { FullScreenSettingsWords.name($0) },
      left: menu(FullScreenSettingsWords.left, choice.leading) { FullScreenSettingsWords.name($0) },
      handles: SwitchRowState(title: FullScreenSettingsWords.handles, detail: nil, isOn: choice.handles),
      sidesFootnote: choice.handles
        ? FullScreenSettingsWords.handlesFootnote : FullScreenSettingsWords.sidesFootnote,
      comesTitle: FullScreenSettingsWords.comes,
      customize: KeyRowEditorWords.title,
      goes: menu(FullScreenSettingsWords.goes, choice.goes) { word($0) },
      pictureTitle: SettingsSection.picture.title,
      moves: menu(FullScreenSettingsWords.moves, choice.moves) { word($0) },
      opensFull: SwitchRowState(title: FullScreenSettingsWords.opensFull, detail: nil, isOn: choice.opensFull),
      pictureFootnote: FullScreenSettingsWords.pictureFootnote,
      helpTitle: MobileSettingsWords.help,
      teachAgain: FullScreenSettingsWords.teachAgain,
      teachFootnote: FullScreenSettingsWords.teachFootnote
    )
  }

  private static func menu<Choice: CaseIterable & Equatable>(
    _ title: String,
    _ chosen: Choice,
    word: (Choice) -> String
  ) -> MenuRowState {
    let choices = Array(Choice.allCases)
    return MenuRowState(title: title, choices: choices.map(word), chosen: choices.firstIndex(of: chosen) ?? .zero)
  }

  private static func word(_ goes: FullScreenGoes) -> String {
    switch goes {
    case .touch: FullScreenSettingsWords.goesAtTouch
    case .rest: FullScreenSettingsWords.goesAfterRest
    case .slide: FullScreenSettingsWords.goesBySlide
    }
  }

  private static func word(_ moves: FullScreenMoves) -> String {
    switch moves {
    case .edge: FullScreenSettingsWords.movesNearEdge
    case .pointer: FullScreenSettingsWords.movesWithPointer
    }
  }
}
