import EchoTestClock
import Testing

@testable import EchoMac

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LoginItemStateTests {
  @Test("a change macOS refuses says so until the switch is where the person put it")
  func refused() async {
    var on = false
    var takes = false
    let state = LoginItemState(
      LoginItem(
        status: { (on, false) },
        set: { wanted in
          if takes {
            on = wanted
          }
          return takes
        },
        openApproval: {}
      )
    )
    state.set(true)
    state.refresh()
    await state.asking?.value
    #expect(state.failed)
    #expect(!state.isOn)
    on = true
    state.refresh()
    await state.asking?.value
    #expect(!state.failed)
    takes = true
    state.set(false)
    await state.asking?.value
    #expect(!state.failed)
    #expect(!state.isOn)
  }

  @Test("approval the person gives in System Settings shows at the next read")
  func approved() async {
    var waits = true
    let state = LoginItemState(LoginItem(status: { (true, waits) }, set: { _ in true }, openApproval: {}))
    await state.asking?.value
    #expect(state.waits)
    waits = false
    state.refresh()
    await state.asking?.value
    #expect(!state.waits)
  }

  @Test("macOS is asked as Echo opens, not once the launch's turn has ended")
  func asksAtOnce() {
    var asked = false
    _ = LoginItemState(
      LoginItem(
        status: {
          asked = true
          return (false, false)
        },
        set: { _ in true },
        openApproval: {}
      )
    )
    #expect(asked)
  }

  @Test("an answer macOS gives late never undoes what the person changed meanwhile")
  func lateAnswer() async {
    let clock = ManualClock()
    var on = false
    let state = LoginItemState(
      LoginItem(
        status: {
          let answer = on
          try? await clock.sleep(for: .seconds(1))
          return (answer, false)
        },
        set: {
          on = $0
          return true
        },
        openApproval: {}
      )
    )
    await clock.untilSleeping()
    state.set(true)
    clock.advance(by: .seconds(1))
    // Asked again after the change, so the first answer has come.
    await clock.untilSleeping()
    #expect(state.isOn)
  }

  @Test("while macOS is asked again, the switch keeps its last answer")
  func keepsTheLast() async {
    let clock = ManualClock()
    let state = LoginItemState(
      LoginItem(
        status: {
          try? await clock.sleep(for: .seconds(1))
          return (true, true)
        },
        set: { _ in true },
        openApproval: {}
      )
    )
    await clock.untilSleeping()
    clock.advance(by: .seconds(1))
    await state.asking?.value
    state.refresh()
    await clock.untilSleeping()
    #expect(state.isOn)
    #expect(state.waits)
  }

  @Test("changes made one after the other reach macOS in turn, so it ends where the person put the switch")
  func inTurn() async {
    var told: [String] = []
    let state = LoginItemState(
      LoginItem(
        status: { (false, false) },
        set: { on in
          told.append("turning \(on)")
          await Task.yield()
          told.append("turned \(on)")
          return true
        },
        openApproval: {}
      )
    )
    state.set(true)
    state.set(false)
    await state.asking?.value
    #expect(told == ["turning true", "turned true", "turning false", "turned false"])
  }
}
