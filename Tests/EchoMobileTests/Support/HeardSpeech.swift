import EchoTestSupport
import Foundation
import Synchronization

@testable import EchoMobile

/// Speech a test makes up: what the microphone would hear, told by the test, and what the app asked of it.
final class HeardSpeech: Sendable {
  private struct State {
    var access: TalkAccess
    var isReady: Bool
    var losses: UInt64 = 0
    var opened = 0
    var finished = 0
    var prepared = 0
    var chosen: [String?] = []
    var heard: AsyncStream<Heard>.Continuation?
  }

  private let state: Mutex<State>
  private let language: TalkLanguage?
  private let answer: TalkAccess

  /// Speech in English, unless the test says otherwise.
  ///
  /// - Parameters:
  ///   - access: Whether Echo may use the microphone at first.
  ///   - answer: What the person says when asked.
  ///   - isReady: Whether the language is on the device at first.
  ///   - language: The language; nil for none this device hears.
  init(
    _ access: TalkAccess = .allowed,
    answer: TalkAccess = .allowed,
    isReady: Bool = true,
    language: TalkLanguage? = .english
  ) {
    state = Mutex(State(access: access, isReady: isReady))
    self.answer = answer
    self.language = language
  }

  /// Opens once the microphone is read no more.
  let closed = Release()
  /// How many times the microphone was opened, and told to finish.
  var opened: Int { state.withLock { $0.opened } }
  var finished: Int { state.withLock { $0.finished } }
  /// The person's choice of a language, each time the language to hear was asked.
  var chosen: [String?] { state.withLock { $0.chosen } }
  /// How many times a language was asked for.
  var prepared: Int { state.withLock { $0.prepared } }

  /// The microphone hears something.
  func hear(_ heard: Heard) {
    let tell = state.withLock { $0.heard }
    tell?.yield(heard)
  }

  /// The device's sound output went away, as headphones taken out.
  func loseOutput() {
    state.withLock { $0.losses += 1 }
  }

  /// The seam that hears it.
  var listening: Listening {
    Listening(
      access: { self.state.withLock { $0.access } },
      ask: {
        self.state.withLock { $0.access = self.answer }
        return self.answer == .allowed
      },
      language: { chosen in
        self.state.withLock { $0.chosen.append(chosen) }
        return self.language
      },
      languages: { [] },
      isReady: { _ in self.state.withLock { $0.isReady } },
      prepare: { _ in
        self.state.withLock {
          $0.prepared += 1
          $0.isReady = true
        }
      },
      listen: { _ in self.listen() },
      outputLosses: { self.state.withLock { $0.losses } },
      rest: {}
    )
  }

  private func listen() -> Listen {
    let (heard, tell) = AsyncStream<Heard>.makeStream()
    tell.onTermination = { _ in self.closed.open() }
    state.withLock {
      $0.opened += 1
      $0.heard = tell
    }
    return Listen(heard: heard) { self.state.withLock { $0.finished += 1 } }
  }
}
