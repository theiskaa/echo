import EchoUI

/// How the person would have it as they talk to type, as they chose in Settings › Keyboard.
nonisolated struct TalkChoice: Equatable, Sendable {
  /// How large their words show.
  var size = TalkSize.standard
  /// The language they talk, as iOS lists it among those they prefer (``TalkLanguage/id``); nil for the first of those
  /// that Echo hears.
  var language: String?
}
