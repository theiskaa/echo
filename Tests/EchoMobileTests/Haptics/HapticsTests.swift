import EchoUI
import Testing

@testable import EchoMobile

@MainActor
struct HapticsTests {
  private let heard = HapticsHeard()
  private var time = Duration.zero

  // Haptics allowed as `allowed` says, played to the test, on a clock the test moves.
  private func haptics(allowed: @escaping () -> Bool = { true }, now: @escaping () -> Duration) -> Haptics {
    Haptics(now: now, player: heard.player, allowed: allowed)
  }

  @Test("nothing plays or is readied while haptics aren't allowed")
  func notAllowed() {
    let haptics = haptics(allowed: { false }, now: { .zero })
    haptics.ready([.grab])
    haptics.feel(.click)
    #expect(heard.played.isEmpty)
    #expect(heard.prepared.isEmpty)
  }

  @Test("each moment plays its own haptic, a tap to click a little under full strength")
  func playsTheMoment() {
    var now = Duration.zero
    let haptics = haptics { now }
    for moment in [HapticMoment.grab, .drop, .latchLocked, .arrowStep, .pasteRefused, .notReached, .click] {
      haptics.feel(moment)
      now += .seconds(1)
    }
    #expect(heard.played == [.rigid, .soft, .medium, .selection, .warning, .error, .light])
    #expect(heard.strengths == [1, 1, 1, 1, 1, 1, TouchLayout.tapFeel])
  }

  @Test("a moment of a stroke plays once in it however often it comes, and again in the next stroke")
  func oncePerStroke() {
    var now = Duration.zero
    let haptics = haptics { now }
    for _ in 0..<5 {
      now += .seconds(1)
      haptics.feel(.place)
    }
    #expect(heard.played == [.soft])
    haptics.ended(.stage)
    now += .seconds(1)
    haptics.feel(.place)
    #expect(heard.played == [.soft, .soft])
  }

  @Test("one stroke ending leaves another's moments as they were")
  func strokesApart() {
    var now = Duration.zero
    let haptics = haptics { now }
    haptics.feel(.keyDown(.escape))
    haptics.feel(.grab)
    haptics.ended(.key(.tab))
    haptics.ended(.stage)
    now += .seconds(1)
    haptics.feel(.keyDown(.escape))
    haptics.feel(.grab)
    #expect(heard.played == [.light, .rigid, .rigid])
  }

  @Test("the same moment plays at most once in the least time between two, others meanwhile still play")
  func leastTime() {
    var now = Duration.zero
    let haptics = haptics { now }
    haptics.feel(.arrowStep)
    now += .milliseconds(30)
    haptics.feel(.arrowStep)
    haptics.feel(.zoomStop)
    now += .milliseconds(30)
    haptics.feel(.arrowStep)
    now = Haptics.least
    haptics.feel(.arrowStep)
    #expect(heard.played == [.selection, .light, .selection])
  }

  @Test("a double click is felt twice, however quick")
  func doubleClickFeltTwice() {
    var now = Duration.zero
    let haptics = haptics { now }
    haptics.feel(.click)
    now += .milliseconds(60)
    haptics.feel(.click)
    #expect(heard.played == [.light, .light])
  }

  @Test("readying a few moments readies each haptic they play once")
  func ready() {
    let haptics = haptics { .zero }
    haptics.ready([.grab, .click, .drop, .holdFull])
    #expect(Set(heard.prepared) == [.rigid, .light, .soft])
    #expect(heard.prepared.count == 3)
  }
}
