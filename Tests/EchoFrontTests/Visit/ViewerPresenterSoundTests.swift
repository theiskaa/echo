import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterSoundTests {
  private func chrome(_ sound: SoundStanding) -> ViewerChromeState {
    var watching = Watching.sample()
    watching.sound = sound
    return ViewerPresenter.chrome(ChromeFacts.sample(.connected(watching), here: .iPad, named: "Studio"))
  }

  @Test("a picture starts with the speaker muted, offering to hear the Mac")
  func mutedFirst() {
    #expect(chrome(.off).sound == SoundButtonState(look: .muted, label: "Hear Studio", value: "Sound off"))
  }

  @Test("each sound state draws its own speaker, symbol and words, and a press mutes only what is asked for")
  func everyState() {
    let table: [(SoundStanding, SoundButtonState, symbol: String, pressHears: Bool)] = [
      (.off, SoundButtonState(look: .muted, label: "Hear Studio", value: "Sound off"), "speaker.slash.fill", true),
      (
        .starting, SoundButtonState(look: .starting, label: "Mute Studio", value: "Sound starting"), "speaker.fill",
        false
      ),
      (
        .asking,
        SoundButtonState(look: .starting, label: "Waiting for Studio to allow sound", value: "Sound waiting"),
        "speaker.fill",
        false
      ),
      (
        .on, SoundButtonState(look: .playing, label: "Mute Studio", value: "Sound playing"), "speaker.wave.2.fill",
        false
      ),
      (
        .unavailable,
        SoundButtonState(
          look: .unavailable,
          label: "Studio's sound isn't available. Try again",
          value: "Sound not available"
        ),
        "speaker.badge.exclamationmark",
        true
      ),
      (
        .denied,
        SoundButtonState(
          look: .refused,
          label: "Studio doesn't allow sound now. Try again",
          value: "Sound not allowed"
        ),
        "speaker.slash",
        true
      ),
      (
        .lost,
        SoundButtonState(
          look: .unavailable,
          label: "Studio's sound stopped. Reconnect to try again",
          value: "Sound not available"
        ),
        "speaker.badge.exclamationmark",
        true
      ),
    ]
    for (standing, button, symbol, pressHears) in table {
      let drawn = chrome(standing).sound
      #expect(drawn == button, "\(standing)")
      #expect(drawn?.symbol == symbol, "\(standing)")
      #expect(drawn?.pressHears == pressHears, "\(standing)")
    }
  }

  @Test("sound playing shows in the stats what an hour of it costs in data; none while it doesn't play")
  func hourInStats() {
    var watching = Watching.sample()
    watching.sound = .on
    watching.soundProfile = .cellular
    let line = ViewerPresenter.stats(watching)
      .first { $0.label == "Sound" }
    #expect(line?.value == "About 36 MB an hour")
    watching.sound = .asking
    let asking = ViewerPresenter.stats(watching)
    #expect(!asking.contains { $0.label == "Sound" })
  }

  @Test("a paused picture has no speaker, so a press can't reach the link that follows")
  func pausedHasNone() {
    var watching = Watching.sample()
    watching.sound = .on
    watching.silent = true
    let facts = ChromeFacts.sample(.connected(watching), here: .iPad, named: "Studio")
    #expect(ViewerPresenter.chrome(facts).sound == nil)
  }

  @Test("with no picture there is no speaker")
  func noPicture() {
    #expect(ViewerPresenter.chrome(ChromeFacts.sample(.connecting, here: .iPad, named: "Studio")).sound == nil)
  }
}
