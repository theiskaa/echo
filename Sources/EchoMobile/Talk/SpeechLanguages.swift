import Foundation
import Speech

/// The languages Apple's speech engine hears on this device. An app reserves a language before the engine hears it, and
/// may hold only a few, so Echo holds the one it hears.
nonisolated enum SpeechLanguages {
  /// What turns a language's speech into words, telling them as they come.
  ///
  /// - Parameter locale: The language.
  /// - Returns: The transcriber, for one listening.
  static func transcriber(for locale: Locale) -> DictationTranscriber {
    DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
  }

  /// The first language the engine has.
  ///
  /// - Parameters:
  ///   - preferred: The languages the person prefers, theirs first.
  ///   - own: The language Echo's own words are in, which names it.
  /// - Returns: The language; nil when the engine has none of them.
  static func first(of preferred: [String], in own: Locale) async -> TalkLanguage? {
    for identifier in preferred {
      if let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: identifier)) {
        return named(locale, among: preferred, in: own)
      }
    }
    return nil
  }

  /// A language with its name, and whether it is the person's only one: English of two countries is one language.
  ///
  /// - Parameters:
  ///   - locale: The language.
  ///   - preferred: The languages the person prefers.
  ///   - own: The language to name it in.
  /// - Returns: The language.
  static func named(_ locale: Locale, among preferred: [String], in own: Locale) -> TalkLanguage {
    let name = locale.language.languageCode.flatMap { own.localizedString(forLanguageCode: $0.identifier) }
    let languages = Set(preferred.map { Locale(identifier: $0).language.languageCode })
    return TalkLanguage(locale: locale, name: name ?? locale.identifier, isOnly: languages.count == 1)
  }

  /// Whether a language is on this device and reserved, so it can be heard at once. It takes 50 to 145 ms the first
  /// time, 3 to 35 ms after, and up to half a second when the language changed (measured on a Mac).
  ///
  /// - Parameter locale: The language.
  /// - Returns: Whether it is; false too where it can't be reserved, which ``prepare(_:)`` then throws.
  static func isReady(_ locale: Locale) async -> Bool {
    guard (try? await reserve(locale)) != nil else {
      return false
    }
    return await AssetInventory.status(forModules: [transcriber(for: locale)]) == .installed
  }

  /// Reserves a language and downloads it if it isn't on this device.
  ///
  /// - Parameter locale: The language.
  /// - Throws: What reserving or downloading it threw.
  static func prepare(_ locale: Locale) async throws {
    try await reserve(locale)
    if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber(for: locale)]) {
      try await request.downloadAndInstall()
    }
  }

  // Before a language is reserved the engine says it isn't on the device, even where it is.
  private static func reserve(_ locale: Locale) async throws {
    for other in await AssetInventory.reservedLocales where other.identifier != locale.identifier {
      await AssetInventory.release(reservedLocale: other)
    }
    try await AssetInventory.reserve(locale: locale)
  }
}
