import EchoFront
import EchoUI

/// Full Screen in Settings on iOS: the keys at the two sides, which side has the tools, where the handle that brings
/// both stands, when they go away, what moves the picture and whether Macs open in it, each menu listing its choices in
/// their own order, so a choice's place is that of its case.
extension MobileSettingsPresenter {
  /// The page.
  ///
  /// - Parameters:
  ///   - choice: Full screen as the person has it.
  ///   - keys: The keys as they arranged them.
  /// - Returns: What it draws.
  static func fullScreen(_ choice: FullScreenChoice, keys: KeyRowChoice) -> MobileFullScreenSettingsState {
    MobileFullScreenSettingsState(
      sidesTitle: FullScreenSettingsWords.sides,
      customize: KeyRowEditorWords.title,
      editor: KeyRowEditorPresenter.sides(keys, tools: choice.tools),
      tools: menu(FullScreenSettingsWords.tools, choice.tools, of: FullScreenChoice.sides) { word($0) },
      handle: menu(FullScreenSettingsWords.handle, choice.handle, of: FullScreenHandlePlace.allCases) { place in
        place.side.map(word) ?? FullScreenSettingsWords.hidden
      },
      goes: menu(FullScreenSettingsWords.goes, choice.goes, of: FullScreenGoes.allCases) { word($0) },
      sidesFootnote: choice.handle == .hidden
        ? FullScreenSettingsWords.slideFootnote : FullScreenSettingsWords.handleFootnote,
      pictureTitle: SettingsSection.picture.title,
      moves: menu(FullScreenSettingsWords.moves, choice.moves, of: FullScreenMoves.allCases) { word($0) },
      opensFull: SwitchRowState(title: FullScreenSettingsWords.opensFull, detail: nil, isOn: choice.opensFull),
      pictureFootnote: FullScreenSettingsWords.pictureFootnote,
      helpTitle: MobileSettingsWords.help,
      teachAgain: FullScreenSettingsWords.teachAgain,
      teachFootnote: FullScreenSettingsWords.teachFootnote
    )
  }

  private static func menu<Choice: Equatable>(
    _ title: String,
    _ chosen: Choice,
    of choices: [Choice],
    word: (Choice) -> String
  ) -> MenuRowState {
    MenuRowState(title: title, choices: choices.map(word), chosen: choices.firstIndex(of: chosen) ?? .zero)
  }

  private static func word(_ side: StageStand.Side) -> String {
    switch side {
    case .leading: FullScreenSettingsWords.onLeft
    case .trailing: FullScreenSettingsWords.onRight
    }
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
