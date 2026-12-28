import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// A password typed for the other Mac's lock screen: when it goes, and what the box says after. No password is ever in
/// an expectation, so none is printed when one fails.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitUnlockTests {
  // The visit's waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let password = ViewerEvent.unlock(HiddenText("open sesame"))

  @Test("a password goes only while the Mac is locked, lets this device unlock and control it, is open and answers")
  func refused() async throws {
    try await atLockScreen { visit, mac, _ in
      let lockScreen = try #require(visit.state.watched)
      let spoils: [(inout Watching) -> Void] = [
        { $0.locked = false },
        { $0.mayUnlock = false },
        { $0.control = .watchOnly },
        { $0.lidClosed = true },
        { $0.silent = true },
      ]
      for spoil in spoils {
        var spoiled = lockScreen
        spoil(&spoiled)
        visit.state.phase = .connected(spoiled)
        visit.send(password)
        #expect(visit.state.unlockTry == .ready)
      }
      visit.state.phase = .reconnecting(lockScreen)
      visit.send(password)
      #expect(visit.state.unlockTry == .ready)
      let sent = try await unlocks(sentBy: visit, to: mac)
      #expect(sent == 0)
    }
  }

  @Test("a password goes once however often it is sent, and the box says the Mac is still locked once the wait is over")
  func sentOnce() async throws {
    try await atLockScreen { visit, mac, studio in
      visit.send(password)
      visit.send(password)
      #expect(visit.state.unlockTry == .sending)
      let sent = try await unlocks(sentBy: visit, to: mac)
      #expect(sent == 1)
      await clock.until(asleep: Visit.unlockWaits)
      await clock.pass(Visit.unlockWaits - .milliseconds(1), answeredBy: studio)
      #expect(visit.state.unlockTry == .sending)
      await clock.pass(.milliseconds(1), answeredBy: studio)
      await untilObserved { visit.shown?.chrome.message?.unlock?.note != nil }
      #expect(visit.state.unlockTry == .stillLocked)
    }
  }

  @Test("a password no message can carry says so at once, and nothing goes")
  func cantGo() async throws {
    try await atLockScreen { visit, mac, _ in
      visit.send(.unlock(HiddenText("open\nsesame")))
      #expect(visit.state.unlockTry == .cantSend)
      let sent = try await unlocks(sentBy: visit, to: mac)
      #expect(sent == 0)
    }
  }

  // Runs `check` with a visit to a Mac at its lock screen, which this device may unlock.
  private func atLockScreen(_ check: (_ visit: Visit, _ mac: Link, _ studio: AnsweringMac) async throws -> Void)
    async throws
  {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    let visit = front.openStudio(on: clock)
    let studio = AnsweringMac(mac)
    try await studio.letIn()
    try await mac.control.send(.notice(.locked))
    try await mac.control.send(.mayUnlock(MayUnlock(allowed: true)))
    await untilObserved { visit.shown?.chrome.message?.unlock != nil }
    try await check(visit, mac, studio)
    visit.disconnect()
  }

  // How many passwords the visit has sent, up to a let go sent now.
  private func unlocks(sentBy visit: Visit, to mac: Link) async throws -> Int {
    visit.session?.send(.letGo(LetGo()))
    var count = 0
    while true {
      switch try await mac.input.receive() {
      case .unlock: count += 1
      case .letGo: return count
      default: break
      }
    }
  }
}
