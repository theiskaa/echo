extension WarningRowState {
  /// What went wrong, the title of its row in the introduction: its first sentence, with no full stop where more
  /// follows.
  var title: String {
    sentences.first.map(String.init) ?? text
  }

  /// What to do about it, under the title: what follows the first sentence; nil where nothing does.
  var detail: String? {
    sentences.dropFirst()
      .first
      .map(String.init)
  }

  private var sentences: [Substring] {
    text.split(separator: ". ", maxSplits: 1)
  }
}
