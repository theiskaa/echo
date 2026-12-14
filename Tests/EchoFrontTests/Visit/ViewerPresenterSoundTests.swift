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
