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
    #expect(chrome(.off).sound == SoundButtonState(look: .muted, label: "Hear Studio"))
  }

  @Test("asked for or playing, the speaker offers to mute; refused or not available, it says so and asks again")
  func looks() {
    #expect(chrome(.starting).sound?.look == .starting)
    #expect(chrome(.on).sound == SoundButtonState(look: .playing, label: "Mute Studio"))
    #expect(chrome(.unavailable).sound?.look == .unavailable)
    #expect(chrome(.denied).sound?.look == .unavailable)
    #expect(chrome(.on).sound?.isOn == true)
    #expect(chrome(.denied).sound?.isOn == false)
  }

  @Test("with no picture there is no speaker")
  func noPicture() {
    #expect(ViewerPresenter.chrome(ChromeFacts.sample(.connecting, here: .iPad, named: "Studio")).sound == nil)
  }
}
