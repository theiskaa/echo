import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct TalkControllerTests {
  // Keys' HID usages.
  private static let a = 0x04
  private static let returnKey = 0x28
  private static let escape = 0x29

  private let clock = ManualClock()
  private let tips = Told<KeyRowTip>()
  // Whether the Mac's sound may come back, each time the microphone closed.
  private let soundReturns = Told<Bool>()

  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }

  // A stage controlling Studio whose person can talk.
  private func made(
    _ speech: HeardSpeech,
    choice: @escaping () -> TalkChoice = { TalkChoice() }
  ) -> (TalkController, StageInput, Recorder<InputMessage>) {
    let (input, sent) = StageInput.controlling(clock: clock)
    let talk = TalkController(input: input, listening: speech.listening, choice: choice, clock: clock)
    talk.hooks = TalkHooks(
      closed: { [soundReturns] in soundReturns.record($0) },
      tell: { [tips] in tips.record($0) }
    )
    return (talk, input, sent)
  }

  // A finger taps the microphone key, all of which is the talk's.
  private func tap(_ talk: TalkController) {
    #expect(talk.takes(.press(.talk)) && talk.takes(.lift(.talk)) && talk.takes(.cancel(.talk)))
  }

  // The microphone tapped and open, and `words` heard.
  private func listening(_ speech: HeardSpeech, _ talk: TalkController, hearing words: String = "") async {
    tap(talk)
    await untilObserved { talk.language != nil }
    speech.hear(.open)
    speech.hear(.words(settled: words, open: ""))
    await untilObserved { talk.talk.phase == .listening && talk.talk.words == words }
  }

  @Test("a tap on the microphone hears the person, and ✓ sends the last words as they settled, once")
  func tapTalkType() async throws {
    let speech = HeardSpeech()
    let (talk, _, sent) = made(speech)
    await listening(speech, talk, hearing: "open the rep")
    #expect(talk.takes(.endTalk(.type)))
    #expect(speech.finished == 1 && sent.all.isEmpty)
    speech.hear(.words(settled: "Open the report", open: ""))
    speech.hear(.ended(.finished))
    await untilObserved { !talk.isOn }
    #expect(try sent.all == [text("Open the report")])
    #expect(soundReturns.all == [true])
  }

  @Test("the microphone opens as the finger lands, and its lift, however late, ends nothing")
  func hearsFromTheLanding() async {
    let speech = HeardSpeech()
    let (talk, _, sent) = made(speech)
    _ = talk.takes(.press(.talk))
    await untilObserved { talk.language != nil }
    speech.hear(.open)
    speech.hear(.words(settled: "well", open: ""))
    await untilObserved { talk.talk.words == "well" }
    _ = talk.takes(.lift(.talk))
    _ = talk.takes(.cancel(.talk))
    #expect(talk.talk.phase == .listening && sent.all.isEmpty)
  }

  @Test("the Keyboard key is the input's own")
  func keyboardKey() {
    let (talk, _, _) = made(HeardSpeech())
    #expect(!talk.takes(.press(.keyboard)) && !talk.takes(.lift(.keyboard)))
    #expect(!talk.isOn)
  }

  @Test("an end tapped before the microphone opened closes the talk")
  func endsWhileOpening() {
    for end in TalkEnd.allCases {
      let (talk, _, sent) = made(HeardSpeech())
      tap(talk)
      _ = talk.takes(.endTalk(end))
      #expect(!talk.isOn && sent.all.isEmpty)
    }
  }

  @Test("what is typed while the last words settle goes after them")
  func typedAfter() async throws {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    await listening(speech, talk, hearing: "git status")
    _ = talk.takes(.endTalk(.type))
    input.type("!")
    #expect(!talk.isOn)
    #expect(try sent.all == [text("git status"), text("!")])
    speech.hear(.ended(.finished))
    while soundReturns.all.isEmpty {
      await MainActor.turn()
    }
    #expect(soundReturns.all == [true])
    #expect(try sent.all == [text("git status"), text("!")])
  }

  @Test("a talk closes the panel of the Mac's commands, which would stand over its words")
  func closesCommands() async {
    let speech = HeardSpeech()
    let (talk, input, _) = made(speech)
    input.row(.showCommands, at: .zero)
    #expect(input.row.commands != nil)
    await listening(speech, talk, hearing: "")
    #expect(input.row.commands == nil)
  }

  @Test("↩ presses Return after the words, and with nothing heard presses nothing")
  func returns() async throws {
    let speech = HeardSpeech()
    let (talk, _, sent) = made(speech)
    for words in ["", "git status"] {
      await listening(speech, talk, hearing: words)
      _ = talk.takes(.endTalk(.typeAndReturn))
      speech.hear(.ended(.finished))
      await untilObserved { !talk.isOn }
      talk.end()
    }
    #expect(
      try sent.all == [text("git status"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
    )
  }

  @Test("✕ closes at once and sends nothing, whatever is still heard")
  func discards() async {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    await listening(speech, talk, hearing: "never mind")
    _ = talk.takes(.endTalk(.discard))
    #expect(!talk.isOn && speech.finished == 1)
    speech.hear(.words(settled: "never mind that", open: ""))
    speech.hear(.ended(.finished))
    await soundReturns.until { [soundReturns] in !soundReturns.all.isEmpty }
    #expect(sent.all.isEmpty && input.typed.attempts.isEmpty)
  }

  @Test("a word tapped closes the microphone and waits over the keyboard, written over, and goes once sent, not before")
  func fixesWord() async throws {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    input.type("so")
    await listening(speech, talk, hearing: "ask the hat for beds")
    #expect(talk.takes(.fixWord(at: 9)))
    #expect(!talk.isOn && speech.finished == 1 && input.typing)
    #expect(input.typed.waiting == " ask the hat for beds" && input.typed.selected == 9..<12)
    // The last reading comes too late to move what is being fixed.
    speech.hear(.words(settled: "Ask the hut for beds.", open: ""))
    speech.hear(.ended(.finished))
    await soundReturns.until { [soundReturns] in soundReturns.all == [true] }
    input.type("hut")
    #expect(try sent.all == [text("so")])
    input.sendTyped(returning: false)
    #expect(try sent.all == [text("so"), text(" ask the hut for beds")])
  }

  @Test("the keyboard a fix brought goes again as the words are sent or thrown away, and one that was up stays")
  func keyboardAfterFix() async {
    for (wasUp, sends) in [(false, true), (false, false), (true, true)] {
      let speech = HeardSpeech()
      let (talk, input, _) = made(speech)
      input.typing = wasUp
      await listening(speech, talk, hearing: "hello")
      _ = talk.takes(.fixWord(at: nil))
      #expect(input.typing && input.typed.selected == nil && input.typed.caret == 5)
      if sends {
        input.sendTyped(returning: false)
      } else {
        input.clearTyped()
      }
      #expect(input.typing == wasUp && !input.typed.said)
    }
  }

  @Test("the keyboard's Return sends words being fixed as ✓ does, pressing no Return on the Mac")
  func returnSendsFixed() async throws {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    await listening(speech, talk, hearing: "git status")
    _ = talk.takes(.fixWord(at: 0))
    input.type("\n")
    #expect(try sent.all == [text("git status")])
  }

  @Test("words are fixed in Line where the person keeps that for the Mac, though the keyboard was away")
  func fixesInLine() async {
    let speech = HeardSpeech()
    let (talk, input, _) = made(speech)
    input.events.lineKept = { true }
    await listening(speech, talk, hearing: "hello")
    _ = talk.takes(.fixWord(at: 0))
    #expect(input.line && input.typed.waiting == "hello" && input.typed.selected == 0..<5)
  }

  @Test("a word tapped with ✓ tapped already, or before any was heard, is left alone")
  func fixesOnlyWhileHeard() async throws {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    await listening(speech, talk)
    _ = talk.takes(.fixWord(at: 0))
    #expect(talk.talk.phase == .listening)
    speech.hear(.words(settled: "hello", open: ""))
    await untilObserved { talk.talk.words == "hello" }
    _ = talk.takes(.endTalk(.type))
    _ = talk.takes(.fixWord(at: 0))
    #expect(talk.talk.phase == .settling && !input.typed.holds)
    speech.hear(.ended(.finished))
    await untilObserved { !talk.isOn }
    #expect(try sent.all == [text("hello")])
  }

  @Test("a word tapped as the words may go to the Mac no more keeps them apart, unsent")
  func fixesTooLate() async {
    let speech = HeardSpeech()
    let (talk, input, _) = made(speech)
    await listening(speech, talk, hearing: "hunter two")
    input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
    _ = talk.takes(.fixWord(at: 0))
    #expect(!talk.isOn && !input.typing)
    #expect(input.typed.attempts.map(\.text) == ["hunter two"])
  }

  @Test("the words settling go where the person chose, whatever they tap next")
  func choosesOnce() async throws {
    let speech = HeardSpeech()
    let (talk, _, sent) = made(speech)
    await listening(speech, talk, hearing: "hello")
    _ = talk.takes(.endTalk(.type))
    _ = talk.takes(.endTalk(.discard))
    speech.hear(.ended(.finished))
    await untilObserved { !talk.isOn }
    #expect(try sent.all == [text("hello")])
  }

  @Test("a visit over before the microphone opened ends the talk")
  func visitOverWhileOpening() {
    let (talk, input, _) = made(HeardSpeech())
    tap(talk)
    talk.end()
    #expect(!talk.isOn && input.endTalk == nil)
  }

  @Test("a talk begun while the one before still closed its microphone hears nothing of it")
  func nextTalk() async {
    let speech = HeardSpeech()
    let (talk, _, sent) = made(speech)
    await listening(speech, talk, hearing: "never mind")
    _ = talk.takes(.endTalk(.discard))
    speech.hear(.ended(.finished))
    tap(talk)
    await speech.closed.wait()
    #expect(talk.talk.phase == .opening && talk.talk.words.isEmpty)
    #expect(sent.all.isEmpty)
  }

  @Test("a hardware key pressed while the last words settle goes after them, and so does a click elsewhere")
  func pressedAfter() async throws {
    for clicks in [false, true] {
      let speech = HeardSpeech()
      let (talk, input, sent) = made(speech)
      await listening(speech, talk, hearing: "git status")
      #expect(!input.began(.test(Self.returnKey)))
      if clicks {
        input.press(
          Click.primary,
          at: CGPoint(x: 10, y: 10),
          in: CGSize(width: 100, height: 100),
          time: .zero,
          by: .keyOrClick,
          reach: .zero
        )
      } else {
        #expect(!input.began(.test(Self.returnKey)))
      }
      #expect(!talk.isOn)
      #expect(try sent.all.first == text("git status"))
      #expect(sent.all.count > 1)
    }
  }

  @Test("the on-screen keyboard is away while the person talks, and back after, but only where it was up")
  func keyboardAway() async {
    for wasUp in [true, false] {
      let speech = HeardSpeech()
      let (talk, input, _) = made(speech)
      input.typing = wasUp
      tap(talk)
      #expect(!input.typing && input.keyboardAsked == wasUp)
      await listening(speech, talk, hearing: "hello")
      _ = talk.takes(.endTalk(.type))
      #expect(!input.typing)
      speech.hear(.ended(.finished))
      await untilObserved { !talk.isOn }
      #expect(input.typing == wasUp)
    }
  }

  @Test("words said with an empty line open go straight to the Mac, and the line is there again with the keyboard")
  func overLine() async throws {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    input.events.lineKept = { true }
    input.typing = true
    #expect(input.line)
    await listening(speech, talk, hearing: "hello")
    _ = talk.takes(.endTalk(.type))
    speech.hear(.ended(.finished))
    await untilObserved { !talk.isOn }
    #expect(try sent.all == [text("hello")])
    #expect(input.typing && input.line)
  }

  @Test("as Echo leaves the front, the microphone closes at once and the words stand on the strip, unsent")
  func cutShort() async {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    await listening(speech, talk, hearing: "a long thought")
    talk.cutShort()
    #expect(!talk.isOn && sent.all.isEmpty)
    #expect(input.typed.attempts == [.init(text: "a long thought", returned: false, reason: .unsent)])
    #expect(soundReturns.all == [false])
    await speech.closed.wait()
  }

  @Test("a password field taking the focus closes the microphone, and gets none of the words, settling ones either")
  func passwordMeanwhile() async {
    for chooses in [false, true] {
      let speech = HeardSpeech()
      let (talk, input, sent) = made(speech)
      await listening(speech, talk, hearing: "hunter two")
      if chooses {
        _ = talk.takes(.endTalk(.type))
      }
      input.fieldHeard(Focus(window: nil, caret: nil, field: .secret, turn: 1))
      speech.hear(.levels([]))
      await untilObserved { !talk.isOn }
      speech.hear(.ended(.finished))
      let returned = chooses ? [true, true] : [true]
      await soundReturns.until { [soundReturns] in soundReturns.all == returned }
      #expect(speech.finished == 1)
      #expect(sent.all.isEmpty)
      #expect(input.typed.attempts.map(\.text) == ["hunter two"])
    }
  }

  @Test("last words slow to settle are waited for a moment, then what was heard goes, and the sound comes back after")
  func neverSettles() async throws {
    let speech = HeardSpeech()
    let (talk, _, sent) = made(speech)
    await listening(speech, talk, hearing: "hello")
    _ = talk.takes(.endTalk(.type))
    await clock.until(asleep: TalkController.settles)
    clock.advance(by: TalkController.settles)
    await untilObserved { !talk.isOn }
    #expect(try sent.all == [text("hello")])
    #expect(soundReturns.all.isEmpty)
    speech.hear(.ended(.finished))
    await soundReturns.until { [soundReturns] in soundReturns.all == [true] }
    #expect(try sent.all == [text("hello")])
  }

  @Test("a silence closes the microphone, counted from the last new word, and the Mac's sound comes back after it")
  func silence() async {
    let speech = HeardSpeech()
    let (talk, input, _) = made(speech)
    tap(talk)
    await untilObserved { talk.language != nil }
    speech.hear(.open)
    await untilObserved { talk.talk.phase == .listening }
    clock.advance(by: .seconds(20))
    speech.hear(.words(settled: "well", open: ""))
    await untilObserved { talk.talk.words == "well" }
    let last = clock.now.advanced(by: TalkController.silence)
    await clock.until(asleepUntil: last)
    clock.advance(by: .seconds(20))
    #expect(talk.isOn)
    clock.advance(by: .seconds(10))
    await untilObserved { !talk.isOn }
    #expect(input.typed.attempts.map(\.text) == ["well"])
    #expect(speech.finished == 1 && soundReturns.all.isEmpty)
    speech.hear(.ended(.finished))
    await soundReturns.until { [soundReturns] in soundReturns.all == [true] }
  }

  @Test("a microphone that never opens closes too, and the sound comes back")
  func neverOpens() async {
    let speech = HeardSpeech()
    let (talk, _, _) = made(speech)
    tap(talk)
    await clock.until(asleep: TalkController.silence)
    clock.advance(by: TalkController.silence)
    await untilObserved { !talk.isOn }
    #expect(soundReturns.all == [true])
  }

  @Test("words said to a Mac that is gone end with its visit, settling ones too, so they wait for no other")
  func visitGone() async {
    for chooses in [false, true] {
      let speech = HeardSpeech()
      let (talk, input, sent) = made(speech)
      await listening(speech, talk, hearing: "for Studio alone")
      if chooses {
        _ = talk.takes(.endTalk(.type))
      }
      // The next Mac may be opened in the same turn.
      input.end()
      #expect(!talk.isOn && input.endTalk == nil)
      #expect(input.typed.attempts.isEmpty)
      #expect(sent.all == [.letGo(LetGo())])
      await speech.closed.wait()
    }
  }

  @Test("what covers a paused picture closes the microphone, as nothing shows that it hears any more")
  func coveredWhilePaused() async {
    let speech = HeardSpeech()
    let (talk, input, _) = made(speech)
    await listening(speech, talk, hearing: "well")
    var paused = ViewerChromeState.studio(.controlling)
    paused.controlReturns = true
    input.draw(paused)
    speech.hear(.levels([]))
    speech.hear(.words(settled: "well then", open: ""))
    await untilObserved { talk.talk.words == "well then" }
    input.cover(true)
    speech.hear(.levels([]))
    await untilObserved { !talk.isOn }
    #expect(input.typed.attempts.map(\.text) == ["well then"])
  }

  @Test("a talk that ended before a word was heard says why: the microphone taken, or Echo's own hearing failed")
  func endedUnheard() async {
    for (end, tip) in [
      (ListenEnd.taken, TalkPresenter.busyTip), (.unavailable, TalkPresenter.unheardTip),
    ] {
      let speech = HeardSpeech()
      let (talk, _, _) = made(speech)
      tap(talk)
      await untilObserved { talk.language != nil }
      speech.hear(.ended(end))
      await untilObserved { !talk.isOn }
      #expect(tips.last == tip)
    }
  }

  @Test("the first tap has iOS ask, and the person is heard as soon as they allow it")
  func firstTap() async {
    let speech = HeardSpeech(.notAsked)
    let (talk, _, _) = made(speech)
    tap(talk)
    await untilObserved { talk.language != nil }
    #expect(talk.isOn && tips.all.isEmpty)
  }

  @Test("allowed while iOS's question still stands over Echo, the person is heard once it is in front again")
  func allowedBehind() async {
    let speech = HeardSpeech(.notAsked)
    let (talk, input, _) = made(speech)
    tap(talk)
    input.activeChanged(false)
    while speech.listening.access() != .allowed {
      await MainActor.turn()
    }
    await MainActor.turn()
    #expect(!talk.isOn && tips.all.isEmpty)
    input.activeChanged(true)
    talk.cameToFront()
    #expect(talk.isOn)
    await untilObserved { talk.language != nil }
  }

  @Test("allowed once Echo no longer controls the Mac, nothing is heard, and a tip says when to talk")
  func allowedLate() async {
    let speech = HeardSpeech(.notAsked)
    let (talk, input, _) = made(speech)
    tap(talk)
    input.draw(.studio(.watching))
    await tips.until { [tips] in !tips.all.isEmpty }
    #expect(tips.all == [TalkPresenter.readyTip])
    #expect(speech.opened == 0 && !talk.isOn)
  }

  @Test("the size and the language are the person's as they stand, and a size changed while they talk shows at once")
  func followsChoice() async {
    let preferences = MobilePreferences(.inMemory(), kind: .iPhone)
    preferences.talk = TalkChoice(size: .larger, language: "nb-NO")
    let speech = HeardSpeech()
    let (talk, _, _) = made(speech) { preferences.talk }
    await listening(speech, talk, hearing: "hei")
    #expect(speech.chosen == ["nb-NO"])
    #expect(talk.state?.size == .larger)
    preferences.talk.size = .smallest
    #expect(talk.state?.size == .smallest)
  }

  @Test("a language that isn't on this device is fetched, and a tip says when to talk")
  func fetchesLanguage() async {
    let speech = HeardSpeech(isReady: false)
    let (talk, _, _) = made(speech)
    tap(talk)
    await tips.until { [tips] in tips.all.count == 2 }
    #expect(tips.all == [TalkPresenter.fetchingTip("English"), TalkPresenter.readyTip])
    #expect(speech.prepared == 1 && speech.opened == 0 && !talk.isOn)
  }

  @Test("while the person practises the trackpad, a tap says to finish or skip that first")
  func practising() {
    let speech = HeardSpeech()
    let (talk, input, _) = made(speech)
    input.touchMode = .trackpad
    input.startLesson()
    #expect(input.practising)
    tap(talk)
    #expect(tips.all == [TalkPresenter.practisingTip])
    #expect(!talk.isOn)
  }

  @Test("with the microphone refused, or no language heard, the tap says why")
  func cannotHear() async {
    for (speech, tip) in [
      (HeardSpeech(.denied), TalkPresenter.deniedTip),
      (HeardSpeech(language: nil), TalkPresenter.unsupportedTip),
    ] {
      let (talk, _, _) = made(speech)
      tap(talk)
      await tips.until { [tips] in tips.last == tip }
      #expect(speech.opened == 0 && !talk.isOn)
    }
  }

  @Test("on a hardware keyboard Return sends and Escape throws away, and no key reaches the Mac while the person talks")
  func hardwareKeys() async throws {
    let speech = HeardSpeech()
    let (talk, input, sent) = made(speech)
    await listening(speech, talk, hearing: "hello")
    #expect(!input.began(.test(Self.a)))
    #expect(!input.ended(.test(Self.a)))
    #expect(talk.talk.phase == .listening)
    #expect(!input.began(.test(Self.returnKey)))
    speech.hear(.ended(.finished))
    await untilObserved { !talk.isOn }
    #expect(!input.ended(.test(Self.returnKey)))
    #expect(try sent.all == [text("hello")])
  }
}
