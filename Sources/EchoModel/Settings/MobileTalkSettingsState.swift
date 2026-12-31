/// Talk in Settings › Keyboard on iOS: how large the words show, over which they show so, and the language the
/// person talks.
public struct MobileTalkSettingsState: Equatable, Sendable {
  /// "Talk", over its rows.
  public var title: String
  /// Words as they would show on the trackpad at the size chosen.
  public var sample: TalkState
  /// "Text Size", the slider from the smallest words to the largest.
  public var size: SliderRowState
  /// "Language", which of the person's languages is heard; nil where there is one at the most.
  public var language: MenuRowState?

  /// Creates the group.
  public init(title: String, sample: TalkState, size: SliderRowState, language: MenuRowState?) {
    self.title = title
    self.sample = sample
    self.size = size
    self.language = language
  }
}
