import EchoUI

/// What shows while the person talks to type, and the tips that say why they can't, or that they can. Pure.
nonisolated enum TalkPresenter {
  /// The person can talk now, as the language came that they had to wait for.
  static let readyTip = tip(TalkWords.readyTitle, TalkWords.readyTip)

  /// Echo may not use the microphone, with the button that opens Settings.
  static let deniedTip = KeyRowTip(
    NoteCardState(
      title: TalkWords.deniedTitle,
      words: TalkWords.deniedTip,
      action: MobileWords.openSettings,
      close: KeyRowWords.closeTip
    )
  )

  /// This device can hear none of the languages the person prefers.
  static let unsupportedTip = tip(TalkWords.unsupportedTitle, TalkWords.unsupportedTip)

  /// The trackpad's lesson is on.
  static let practisingTip = tip(TalkWords.practisingTitle, TalkWords.practisingTip)

  /// The Mac's field is a password field.
  static let passwordTip = tip(TalkWords.passwordTitle, TalkWords.passwordTip)

  /// A call, or another app, has the microphone.
  static let busyTip = tip(TalkWords.busyTitle, TalkWords.busyTip)

  /// The speech engine failed, or the microphone is missing or changed, with nobody else to blame.
  static let unheardTip = tip(TalkWords.unheardTitle, TalkWords.unheardTip)

  /// iOS's own dictation hears the person.
  static let dictatingTip = tip(TalkWords.dictatingTitle, TalkWords.dictatingTip)

  /// Something typed waits, or Line is on.
  static let unfinishedTip = tip(TalkWords.unfinishedTitle, TalkWords.unfinishedTip)

  /// A language is on its way to this device.
  static func fetchingTip(_ language: String) -> KeyRowTip {
    tip(TalkWords.fetchingTitle(language), TalkWords.fetchingTip)
  }

  /// A language didn't come.
  static func notFetchedTip(_ language: String) -> KeyRowTip {
    tip(TalkWords.notFetchedTitle(language), TalkWords.notFetchedTip)
  }

  private static func tip(_ title: String, _ words: String) -> KeyRowTip {
    KeyRowTip(NoteCardState(title: title, words: words, close: KeyRowWords.closeTip))
  }

  /// The talk as it shows.
  ///
  /// - Parameters:
  ///   - talk: The talk.
  ///   - language: The language it is heard in; nil until known.
  ///   - size: How large the person chose the words.
  /// - Returns: What shows; nil while nobody talks.
  static func state(_ talk: Talk, language: TalkLanguage?, size: TalkSize) -> TalkState? {
    talk.isOn ? shown(talk, language: language, size: size) : nil
  }

  private static func shown(_ talk: Talk, language: TalkLanguage?, size: TalkSize) -> TalkState {
    TalkState(
      settled: talk.settled,
      open: talk.open,
      isRightToLeft: language?.locale.language.characterDirection == .rightToLeft,
      size: size,
      placeholder: placeholder(talk, language),
      hint: TalkWords.tap,
      end: talk.end,
      hears: talk.phase == .listening,
      type: KeyRowWords.send,
      typeAndReturn: KeyRowWords.sendAndReturn,
      discard: KeyRowWords.discard,
      fix: TalkWords.fix
    )
  }

  /// Words as they show while the person talks, for Settings.
  ///
  /// - Parameters:
  ///   - words: The words.
  ///   - size: How large the person chose them.
  /// - Returns: What shows.
  static func sample(_ words: String, size: TalkSize) -> TalkState {
    var talk = Talk()
    talk.begin()
    talk.heard(settled: words, open: "")
    return shown(talk, language: nil, size: size)
  }

  private static func placeholder(_ talk: Talk, _ language: TalkLanguage?) -> String {
    guard talk.phase != .opening else {
      return TalkWords.opening
    }
    guard let language, !language.isOnly else {
      return TalkWords.listening
    }
    return TalkWords.listening(in: language.name)
  }
}
