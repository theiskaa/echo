import EchoLink
import EchoTestSupport
import EchoUI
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
    #expect(chrome(.off).sound == SoundButtonState(look: .muted, label: "Hear Studio", value: "Off"))
  }

  @Test("asked for or playing, the speaker offers to mute; refused, not available or lost, it says so and asks again")
  func looks() {
    #expect(chrome(.starting).sound == SoundButtonState(look: .starting, label: "Mute Studio", value: "Starting"))
    #expect(chrome(.on).sound == SoundButtonState(look: .playing, label: "Mute Studio", value: "Playing"))
    #expect(chrome(.unavailable).sound?.look == .unavailable)
    #expect(chrome(.denied).sound?.look == .refused)
    #expect(chrome(.lost).sound?.label == "Studio's sound stopped. Reconnect to try again")
    #expect(chrome(.on).sound?.pressHears == false)
    #expect(chrome(.starting).sound?.pressHears == false)
    #expect(chrome(.denied).sound?.pressHears == true)
  }

  @Test("while the person at the Mac is asked the speaker waits, a press mutes, and a no says not allowed")
  func asked() {
    let waiting = chrome(.asking).sound
    #expect(waiting == SoundButtonState(look: .starting, label: "Waiting for Studio to allow sound", value: "Waiting"))
    #expect(waiting?.pressHears == false)
    #expect(chrome(.denied).sound?.value == "Not allowed")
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
