import Observation

/// The languages the person can choose to talk in, for Settings: those they prefer that this device hears. They are
/// read as Settings opens, off the main actor, and the last ones read stand meanwhile.
@Observable
final class TalkLanguageList {
  /// The languages, in the person's order.
  private(set) var languages: [TalkLanguage] = []
  @ObservationIgnored private let listening: Listening

  /// Creates it, with none read.
  ///
  /// - Parameter listening: How the person is heard.
  init(_ listening: Listening) {
    self.listening = listening
  }

  /// Reads them.
  func read() {
    let listening = listening
    // Unstructured: one short question to the speech engine, which runs to its end.
    Task { [weak self] in
      let heard = await listening.languages()
      if let self, languages != heard {
        languages = heard
      }
    }
  }
}
