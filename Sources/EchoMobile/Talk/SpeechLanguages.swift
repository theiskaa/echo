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

  /// The first language the engine has, the one the person chose before the others.
  ///
  /// - Parameters:
  ///   - preferred: The languages the person prefers, theirs first.
  ///   - chosen: The one of them they chose to talk in; nil for none.
  ///   - own: The language Echo's own words are in, which names it.
  /// - Returns: The language; nil when the engine has none of them.
  static func first(of preferred: [String], chosen: String?, in own: Locale) async -> TalkLanguage? {
    for id in order(preferred, chosen: chosen) {
      if let locale = await heard(id) {
        return named(id, as: locale, among: preferred, in: own)
      }
    }
    return nil
  }

  /// Every language the engine has of those the person prefers, each once. The engine tells one in about 1 ms, the
  /// first in 74 ms (measured on a Mac), and isn't asked where there is nothing to choose.
  ///
  /// - Parameters:
  ///   - preferred: The languages the person prefers, theirs first.
  ///   - own: The language Echo's own words are in, which names them.
  /// - Returns: The languages, in the person's order.
  static func all(of preferred: [String], in own: Locale) async -> [TalkLanguage] {
    guard preferred.count > 1 else {
      return []
    }
    var languages: [TalkLanguage] = []
    for id in preferred {
      if let locale = await heard(id), !languages.contains(where: { $0.locale == locale }) {
        languages.append(named(id, as: locale, among: preferred, in: own))
      }
    }
    return toldApart(languages, in: own)
  }

  /// The languages to try, in turn: the one the person chose while they still prefer it, then the others in their
  /// order.
  ///
  /// - Parameters:
  ///   - preferred: The languages the person prefers.
  ///   - chosen: The one they chose; nil for none.
  /// - Returns: The languages.
  static func order(_ preferred: [String], chosen: String?) -> [String] {
    guard let chosen, preferred.contains(chosen) else {
      return preferred
    }
    return [chosen] + preferred.filter { $0 != chosen }
  }

  /// Languages of one name each with their country too, as English of two countries.
  ///
  /// - Parameters:
  ///   - languages: The languages.
  ///   - own: The language to name them in.
  /// - Returns: The languages, no two of one name.
  static func toldApart(_ languages: [TalkLanguage], in own: Locale) -> [TalkLanguage] {
    languages.map { language in
      guard languages.count(where: { $0.name == language.name }) > 1 else {
        return language
      }
      let name = own.localizedString(forIdentifier: language.locale.identifier) ?? language.locale.identifier
      return TalkLanguage(id: language.id, locale: language.locale, name: name, isOnly: language.isOnly)
    }
  }

  private static func heard(_ id: String) async -> Locale? {
    await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: id))
  }

  /// A language with its name, and whether it is the person's only one: English of two countries is one language.
  ///
  /// - Parameters:
  ///   - id: The language as the person prefers it.
  ///   - locale: The language as the engine names it.
  ///   - preferred: The languages the person prefers.
  ///   - own: The language to name it in.
  /// - Returns: The language.
  static func named(_ id: String, as locale: Locale, among preferred: [String], in own: Locale) -> TalkLanguage {
    let name = locale.language.languageCode.flatMap { own.localizedString(forLanguageCode: $0.identifier) }
    let languages = Set(preferred.map { Locale(identifier: $0).language.languageCode })
    return TalkLanguage(id: id, locale: locale, name: name ?? locale.identifier, isOnly: languages.count == 1)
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
