import AVFAudio
import EchoLink
import Speech

/// One listening, from the tap to the last word: it opens the microphone, has Apple's speech engine hear a language,
/// and tells what it hears. However it ends, it says so once, last, the microphone closed and the audio session let go.
actor SpeechListener {
  // How long after the person is done is still heard. A word cut 100 ms short is lost or changed (measured on a Mac);
  // this much is a guess until people try it.
  private static let tail = 0.15
  // The longest the microphone stays open after they are done, should it give no more: the buffer that holds the tail's
  // end comes up to 100 ms after it, and a little is left over. Not measured on a device.
  private static let tailLasts = Duration.milliseconds(300)
  // The longest the last words are waited for: they take 30 to 110 ms (measured on a Mac).
  private static let settling = Duration.seconds(1)

  private let microphone: Microphone
  private let telling: AsyncStream<Heard>.Continuation
  private let clock: any Clock<Duration>
  private var ear: Ear?
  // Why it ends: the first reason stands.
  private let ends: AsyncStream<ListenEnd>
  private let ending: AsyncStream<ListenEnd>.Continuation

  /// A listening, not yet begun.
  ///
  /// - Parameters:
  ///   - microphone: The microphone it opens, for itself alone.
  ///   - telling: Told what it hears, and finished as it ends.
  ///   - clock: Times the wait for the last sound and the last words.
  init(microphone: Microphone, telling: AsyncStream<Heard>.Continuation, clock: any Clock<Duration>) {
    self.microphone = microphone
    self.telling = telling
    self.clock = clock
    (ends, ending) = AsyncStream.makeStream(bufferingPolicy: .bufferingOldest(1))
  }

  /// Hears a language until it is told to finish, the microphone is taken, or its task is cancelled, which closes the
  /// microphone at once and waits for no more words.
  ///
  /// - Parameter locale: The language, ready on this device.
  func run(_ locale: Locale) async {
    let transcriber = SpeechLanguages.transcriber(for: locale)
    // The models stay in memory between listenings: opening takes 4 to 8 ms then, 70 to 170 ms without (measured on
    // a Mac).
    let analyzer = SpeechAnalyzer(
      modules: [transcriber],
      options: .init(priority: .userInitiated, modelRetention: .lingering)
    )
    guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]), !Task.isCancelled
    else {
      return end(.unavailable)
    }
    // The microphone first: what is said while the engine opens waits in the stream.
    let (sound, input) = AsyncStream.makeStream(of: AnalyzerInput.self)
    let ear = Ear(to: format, input: input, heard: telling)
    self.ear = ear
    do {
      try await microphone.open(into: ear) { [ending] why in ending.yield(why) }
    } catch {
      Log.sound.error("The microphone didn't open: \(error, privacy: .public)")
      return end(error is Microphone.NoInput ? .unavailable : .taken)
    }
    // Unstructured: it hears while this waits for the end, and is cancelled below, not waited for past its time.
    let hearing = Task { await hear(sound, with: analyzer, transcriber) }
    let why = await ends.first { _ in true } ?? .finished
    await microphone.close()
    ear.close()
    let pause: @Sendable (Duration) async throws -> Void = { [clock] in try await clock.sleep(for: $0) }
    // Out of time, what was heard stands.
    try? await withDeadline(
      Self.settling,
      failure: CancellationError(),
      cancelled: CancellationError(),
      pause: pause
    ) { () async throws(CancellationError) in
      await hearing.value
    }
    end(why)
    hearing.cancel()
    await analyzer.cancelAndFinishNow()
  }

  /// The person is done: a little more is heard, then the microphone closes and the last words settle.
  func finish() async {
    if let ear {
      ear.hear(until: mach_absolute_time() + AVAudioTime.hostTime(forSeconds: Self.tail)) { [ending] in
        ending.yield(.finished)
      }
      try? await clock.sleep(for: Self.tailLasts)
    }
    ending.yield(.finished)
  }

  private func end(_ why: ListenEnd) {
    telling.yield(.ended(why))
    telling.finish()
  }

  // Hears the sound to its end, telling the words as they come.
  private func hear(
    _ sound: AsyncStream<AnalyzerInput>,
    with analyzer: SpeechAnalyzer,
    _ transcriber: DictationTranscriber
  ) async {
    do {
      async let read: Void = tellWords(of: transcriber)
      if let last = try await analyzer.analyzeSequence(sound) {
        try await analyzer.finalizeAndFinish(through: last)
      } else {
        await analyzer.cancelAndFinishNow()
      }
      try await read
    } catch {
      guard !Task.isCancelled else {
        return
      }
      Log.sound.error("The speech engine stopped: \(error, privacy: .public)")
      ending.yield(.unavailable)
    }
  }

  private func tellWords(of transcriber: DictationTranscriber) async throws {
    var settled = ""
    for try await result in transcriber.results where ear?.hasSound == true {
      let words = String(result.text.characters)
      if result.isFinal {
        settled += words
      }
      telling.yield(.words(settled: settled, open: result.isFinal ? "" : words))
    }
  }
}
