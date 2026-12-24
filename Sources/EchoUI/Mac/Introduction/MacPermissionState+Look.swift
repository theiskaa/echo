extension MacPermissionState {
  /// What its tile is drawn as.
  var tile: IntroductionTile.Look {
    if case .on = standing { .done } else { .plain }
  }

  /// Whether it is drawn quieter: off, and not the one to do now.
  var isDimmed: Bool {
    switch standing {
    case .next, .passed: true
    case .on, .present, .asked: false
    }
  }

  /// What VoiceOver calls its row: what a click on it does, else all its words.
  var called: String {
    ask?.title ?? words
  }

  /// All its words, which VoiceOver says after what a click does: its name, what its row ends in, and what it says.
  var words: String {
    let end: String? =
      switch standing {
      case .on(let word), .next(let word): word
      case .present, .asked, .passed: nil
      }
    return [title, end, detail]
      .compactMap(\.self)
      .joined(separator: ", ")
  }
}
