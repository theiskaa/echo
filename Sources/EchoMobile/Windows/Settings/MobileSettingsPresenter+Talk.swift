import EchoFront
import EchoUI

/// Talk in Settings › Keyboard: Text Size, a slider of five steps under words that show as they would on the
/// trackpad, and Language, which of the person's languages Echo hears, where it hears more than one of them. The first
/// language is the one heard with none chosen, so choosing it goes back to the person's own order.
extension MobileSettingsPresenter {
  /// Settings' Talk.
  ///
  /// - Parameters:
  ///   - choice: What the person chose.
  ///   - languages: The languages they can choose from.
  /// - Returns: What it draws.
  static func talk(_ choice: TalkChoice, languages: [TalkLanguage]) -> MobileTalkSettingsState {
    let sizes = TalkSize.allCases.count
    return MobileTalkSettingsState(
      title: KeyRowKeyWords.talk,
      sample: TalkPresenter.sample(MobileSettingsWords.talkSample, size: choice.size),
      size: SliderRowState(
        title: MobileSettingsWords.talkSize,
        steps: sizes,
        step: choice.size.rawValue,
        spoken: MobileSettingsWords.step(choice.size.rawValue + 1, of: sizes),
        ends: .textSize
      ),
      language: languages.count > 1
        ? MenuRowState(
          title: MobileSettingsWords.talkLanguage,
          choices: languages.map(\.name),
          chosen: languages.firstIndex { $0.id == choice.language } ?? .zero
        ) : nil
    )
  }

  /// The language to keep for Language's choice at `place`.
  ///
  /// - Parameters:
  ///   - place: The choice's place in the menu.
  ///   - languages: The languages in the menu.
  /// - Returns: The language's ``TalkLanguage/id``; nil for the first, as for a place the menu doesn't have.
  static func talkLanguage(_ place: Int, of languages: [TalkLanguage]) -> String? {
    place > .zero && languages.indices.contains(place) ? languages[place].id : nil
  }
}
