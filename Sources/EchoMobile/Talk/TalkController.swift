import EchoFront
import EchoUI
import Observation

/// The person talking to type on the stage: the microphone key, or the action that does the same, opens the
/// microphone, the words show as they are heard, and the end the person taps sends them to the Mac or throws them away
/// (``Talk``). A tap on a word has the person fix it in the typing strip instead, before they send it. Cut short, as
/// control goes, a password field takes the focus, a call comes or Echo leaves the front, the words stay in the strip,
/// unsent. The first time, iOS asks for the microphone, and where the language has to be fetched a tip says when they
/// can talk. Nothing listens or waits while nobody talks.
@Observable
final class TalkController {
  /// How long the microphone stays open with nothing new heard, so one forgotten closes.
  /// Not measured: longer than anyone thinks over a sentence.
  static let silence = Duration.seconds(30)

  /// How long the last words may take once the person chose; then what was heard goes as it is. They took 189 to 468
  /// ms on a Mac (macOS 27.0.1), and the listener itself gives up on them after about 1.3 s. The Mac's sound waits for
  /// the listener to end, even past this, as only then is the microphone known to be closed.
  static let settles = Duration.milliseconds(1500)

  /// What it asks of the stage.
  @ObservationIgnored var hooks = TalkHooks()
  /// The talk as it is.
  private(set) var talk = Talk()
  /// The language it is heard in, once known.
  private(set) var language: TalkLanguage?
  /// What shows of it; nil while nobody talks.
  var state: TalkState? {
    TalkPresenter.state(talk, language: language, size: choice().size)
  }
  /// Whether the person talks, or their last words settle.
  var isOn: Bool {
    talk.isOn
  }
  /// How loud the person is, for the meter alone.
  @ObservationIgnored let beat = TalkBeat()
  /// Where the words stand on the pad, for a tap there to find one.
  @ObservationIgnored let touch = TalkTouch()
  @ObservationIgnored private let input: StageInput
  @ObservationIgnored private let listening: Listening
  @ObservationIgnored private let choice: () -> TalkChoice
  // Waits out a silence, or the last words.
  @ObservationIgnored private let wait: Hold
  // The listening under way, until its microphone let go.
  @ObservationIgnored private var listen: Listen?
  @ObservationIgnored private var hearing: Task<Void, Never>?
  // Asks for the microphone or fetches a language; nil while neither.
  @ObservationIgnored private var readying: Task<Void, Never>?
  // Whether the person let Echo hear them while iOS's question still stood in front of it.
  @ObservationIgnored private var allowedBehind = false

  /// Creates it, with nobody talking.
  ///
  /// - Parameters:
  ///   - input: The stage's input, which types what is said.
  ///   - listening: How the person is heard.
  ///   - choice: The size and the language the person chose, read afresh each time.
  ///   - clock: What waits are timed on.
  init(input: StageInput, listening: Listening, choice: @escaping () -> TalkChoice, clock: any Clock<Duration>) {
    self.input = input
    self.listening = listening
    self.choice = choice
    wait = Hold(on: clock)
  }

  isolated deinit {
    hearing?.cancel()
    readying?.cancel()
  }

  /// Takes what the person does with the microphone key, the three ends and the words. It hears them from the moment a
  /// finger lands on it, so who talks before lifting it is heard whole.
  ///
  /// - Parameter event: What happened on the row.
  /// - Returns: Whether that is all of it, so the input never sees it.
  func takes(_ event: KeyRowEvent) -> Bool {
    switch event {
    case .press(.talk), .activate(.talk): begin()
    case .lift(.talk), .cancel(.talk): break
    case .endTalk(let end): choose(end)
    case .fixWord(let letter): fix(at: letter)
    default: return false
    }
    return true
  }

  /// Echo leaves the front before the person chose an end: the microphone closes now, and their words stay in the
  /// strip, unsent.
  func cutShort() {
    guard talk.isOn else {
      return
    }
    let words = talk.words
    stop()
    input.keepSaid(words)
  }

  /// Echo is in front again: a person who let it hear them while iOS's question stood over it is heard now.
  func cameToFront() {
    if allowedBehind {
      allowed()
    }
  }

  /// The visit is over: what was said goes with it, and so does what hearing kept in memory.
  func end() {
    allowedBehind = false
    guard talk.isOn || language != nil else {
      return
    }
    stop()
    language = nil
    let listening = listening
    // Unstructured: a short hop off the main actor, which runs to its end.
    Task { await listening.rest() }
  }

  private func begin() {
    guard !talk.isOn else {
      return
    }
    switch TalkGate.of(input) {
    case .shut: return
    case .practising: hooks.tell(TalkPresenter.practisingTip)
    case .password: hooks.tell(TalkPresenter.passwordTip)
    case .dictating: hooks.tell(TalkPresenter.dictatingTip)
    case .unfinished: hooks.tell(TalkPresenter.unfinishedTip)
    case .open:
      switch listening.access() {
      case .denied: hooks.tell(TalkPresenter.deniedTip)
      case .notAsked: ask()
      case .allowed: open()
      }
    }
  }

  // MARK: The microphone

  // iOS asks once ever. Allowed, the person is heard at once, or once Echo is back in front of the question; where the
  // language isn't here yet, it is fetched and they are told when to talk.
  private func ask() {
    guard readying == nil else {
      return
    }
    let listening = listening
    // Unstructured: waits for the person's answer to iOS; cancelled as this goes.
    readying = Task { [weak self] in
      let allows = await listening.ask()
      self?.readying = nil
      guard allows, let self else {
        return
      }
      if input.isActive {
        allowed()
      } else {
        allowedBehind = true
      }
    }
  }

  private func allowed() {
    allowedBehind = false
    if TalkGate.of(input) == .open {
      open()
    } else {
      hooks.tell(TalkPresenter.readyTip)
    }
  }

  // Has a language put on this device, and says so before and after; one at a time.
  private func fetch(_ language: TalkLanguage) {
    hooks.tell(TalkPresenter.fetchingTip(language.name))
    guard readying == nil else {
      return
    }
    let listening = listening
    // Unstructured: a download that outlasts the tap that asked for it; cancelled as this goes.
    readying = Task { [weak self] in
      let came: Bool
      do {
        try await listening.prepare(language.locale)
        came = true
      } catch {
        Log.talk.error("A language didn't come: \(error, privacy: .public)")
        came = false
      }
      guard let self else {
        return
      }
      readying = nil
      if came {
        hooks.tell(TalkPresenter.readyTip)
      } else {
        hooks.tell(TalkPresenter.notFetchedTip(language.name))
      }
    }
  }

  private func open() {
    // A talk just ended may still be settling its microphone: this one takes it over.
    hearing?.cancel()
    listen = nil
    change { $0.begin() }
    // The panel of the Mac's commands, or the card of its windows, would stand over the words.
    input.row(.closeCommands, at: input.elapsed())
    input.settleTalk = { [weak self] in
      if self?.talk.phase == .settling {
        self?.settled()
      }
    }
    input.endTalk = { [weak self] end in
      if let end {
        self?.choose(end)
      } else {
        self?.end()
      }
    }
    input.fixWord = { [weak self] point in
      guard let self, talk.phase == .listening, let letter = touch.letter(at: point) else {
        return false
      }
      fix(at: letter)
      return true
    }
    waitOutSilence()
    let listening = listening
    let chosen = choice().language
    // Unstructured: hears for as long as the talk lasts, and until its microphone let go; cancelled as the talk is cut
    // short, a newer one begins or this goes.
    hearing = Task { [weak self] in
      guard let language = await listening.language(chosen) else {
        self?.refuseOpening { $0.hooks.tell(TalkPresenter.unsupportedTip) }
        return
      }
      guard await listening.isReady(language.locale) else {
        self?.refuseOpening { $0.fetch(language) }
        return
      }
      guard let heard = self?.start(language) else {
        return
      }
      // What came as it was cancelled is an older talk's, and none of the one that took its place.
      for await each in heard where !Task.isCancelled {
        self?.took(each)
      }
    }
  }

  // The person can't be heard yet: the talk closes and `why` says so, but not to one who ended it already.
  private func refuseOpening(_ why: (TalkController) -> Void) {
    guard !Task.isCancelled, talk.phase == .opening else {
      return
    }
    close()
    hooks.closed(true)
    why(self)
  }

  // Opens the microphone, unless the talk ended meanwhile.
  private func start(_ language: TalkLanguage) -> AsyncStream<Heard>? {
    guard !Task.isCancelled, talk.phase == .opening else {
      return nil
    }
    self.language = language
    hooks.opens()
    let listen = listening.listen(language.locale)
    self.listen = listen
    return listen.heard
  }

  // What the microphone hears, ten times a second while it is open: the words stay here once they may go to the Mac no
  // more, as control or the Mac's field changed. Over a pause control comes back from, the person talks on.
  private func took(_ heard: Heard) {
    if talk.isOn, !input.takesSpeech {
      endUnsent()
    }
    switch heard {
    case .open:
      change { $0.opened() }
      if talk.phase == .listening {
        input.haptics.feel(.talkOpened)
        waitOutSilence()
      }
    case .levels(let levels):
      if talk.phase == .listening {
        beat.hear(levels)
      }
    case .words(let settled, let open):
      change { $0.heard(settled: settled, open: open) }
      waitOutSilence()
    case .ended(let why):
      ended(why)
    }
  }

  // A microphone that hears nothing new, or never opens, closes by itself.
  private func waitOutSilence() {
    guard talk.isOn, talk.phase != .settling else {
      return
    }
    wait.start(for: Self.silence) { [weak self] in self?.endUnsent() }
  }

  // MARK: The end

  // The person chose an end. Thrown away, or with no microphone yet, the talk closes now; the microphone still lets go
  // in its own time.
  private func choose(_ end: TalkEnd) {
    guard talk.isOn, talk.phase != .settling else {
      return
    }
    wait.stop()
    listen?.finish()
    guard listen != nil else {
      close()
      // A talk before this one may have left the sound quiet, its microphone taken over.
      hooks.closed(true)
      return
    }
    guard end != .discard else {
      close()
      return
    }
    change { $0.choose(end) }
    wait.start(for: Self.settles) { [weak self] in self?.settled() }
  }

  // The person fixes a word, or all they said with none: the microphone closes as at ✕, and the words as they show,
  // whose last reading could move the one they tapped, wait in the strip for them to send.
  private func fix(at letter: Int?) {
    guard talk.phase == .listening, !talk.words.isEmpty else {
      return
    }
    guard input.takesSpeech else {
      endUnsent()
      return
    }
    listen?.finish()
    input.fix(talk.words, at: letter.flatMap(talk.word(at:)))
    close()
  }

  // The person is heard no more, by no choice of theirs: their words stay in the strip, unsent, and the microphone lets
  // go in its own time, so the Mac's sound comes back after it. One that never opened closes now, as it may never say
  // so.
  private func endUnsent() {
    guard talk.phase != .opening else {
      stop(soundReturns: true)
      return
    }
    if talk.phase == .listening {
      listen?.finish()
    }
    let words = talk.words
    close()
    input.keepSaid(words)
  }

  // The last words settled: they go to the Mac.
  private func settled() {
    guard input.takesSpeech else {
      endUnsent()
      return
    }
    let words = talk.words
    input.settleTalk = nil
    // Before the talk closes, as the keyboard that comes back then may begin a line, which isn't for these words.
    input.say(words, returning: talk.end == .typeAndReturn)
    close()
    // Over a paused picture they wait, as the strip says.
    if !words.isEmpty, input.controlling {
      hooks.announce(TalkWords.sent(words))
    }
  }

  // The microphone let go: by the person's choice, or taken by a call or another app, when their words stay unsent and
  // the Mac's sound quiet.
  private func ended(_ why: ListenEnd) {
    switch talk.phase {
    case .off: break
    case .settling: settled()
    case .opening, .listening:
      let words = talk.words
      if words.isEmpty {
        hooks.tell(why == .taken ? TalkPresenter.busyTip : TalkPresenter.unheardTip)
      }
      close()
      input.keepSaid(words)
    }
    listen = nil
    hearing = nil
    hooks.closed(why != .taken)
  }

  // The microphone closes at once, whatever it still heard; the Mac's sound comes back where the caller says so.
  private func stop(soundReturns: Bool = false) {
    close()
    listen = nil
    hearing?.cancel()
    hearing = nil
    hooks.closed(soundReturns)
  }

  private func close() {
    wait.stop()
    input.endTalk = nil
    input.settleTalk = nil
    input.fixWord = nil
    beat.clear()
    change { $0 = Talk() }
  }

  // Changes the talk, told only where something changed.
  private func change(_ body: (inout Talk) -> Void) {
    var changed = talk
    body(&changed)
    if changed != talk {
      talk = changed
    }
  }
}
