import Foundation

/// The language Echo hears a person in: the one they chose of those they prefer, or else the first of them that the
/// speech engine has.
nonisolated struct TalkLanguage: Equatable, Sendable {
  /// The language as iOS lists it among those the person prefers, such as "en-GB", which a choice is kept by.
  let id: String
  /// The language, as the engine names it.
  let locale: Locale
  /// Its name, as the person's own language says it, such as "English".
  let name: String
  /// Whether the person prefers no other language; where they do, the screen names the one heard.
  let isOnly: Bool
}
