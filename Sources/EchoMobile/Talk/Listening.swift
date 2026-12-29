import Foundation

/// How Echo hears the person and tells their words, as a seam: live through Apple's own speech engine, which works on
/// this device alone, and made up in tests and samples.
nonisolated struct Listening: Sendable {
  /// Whether Echo may use the microphone.
  var access: @Sendable () -> TalkAccess
  /// Has iOS ask the person for it, once ever: whether they let it.
  var ask: @Sendable () async -> Bool
  /// The language to hear the person in: the one they chose (``TalkLanguage/id``), or else the first of those they
  /// prefer that it can hear; nil when it hears none of them.
  var language: @Sendable (_ chosen: String?) async -> TalkLanguage?
  /// The languages the person prefers that it can hear, to choose from.
  var languages: @Sendable () async -> [TalkLanguage]
  /// Whether a language is on this device, so ``listen`` can start at once; it never downloads one.
  var isReady: @Sendable (Locale) async -> Bool
  /// Has a language put on this device, and returns once it is there; throws when it can't be.
  var prepare: @Sendable (Locale) async throws -> Void
  /// Opens the microphone and hears a language, until told to finish.
  var listen: @Sendable (Locale) -> Listen
  /// How many times this device's sound output went away under the app, as headphones taken out, for the app's life.
  var outputLosses: @Sendable () -> UInt64
  /// Nothing more will be heard for a while: what the engine keeps in memory may go.
  var rest: @Sendable () async -> Void
}
