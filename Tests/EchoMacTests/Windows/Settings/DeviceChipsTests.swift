import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import Foundation
import Synchronization
import Testing

@testable import EchoMac

/// Control, Sound and Unlock on a device's card in Settings while the person's answer is being saved.
@MainActor
struct DeviceChipsTests {
  private let preferences = Preferences(PreferenceStore.inMemory())
  private let identity = Identity.sample("home")
  private let key = KeyHash.sample("phone")

  @Test("a chip shows the answer being saved at once, so the next click turns that round and the last one is kept")
  func lastClickWins() async throws {
    let echo = try await echo(keeping: .unsaved())
    #expect(isOn(echo) == [true, true, true])
    echo.send(.letControl(key, false))
    #expect(isOn(echo) == [false, true])
    #expect(chips(echo).first?.event == .letControl(try #require(echo.macs.first).rowID, true))
    echo.send(.letControl(key, true))
    #expect(isOn(echo) == [true, true, false])
    await echo.leaveSaves?.value
    #expect(echo.answersSaving.isEmpty)
    #expect(isOn(echo) == [true, true, false])
  }

  @Test("a chip goes back to what is saved when its answer couldn't be")
  func goesBack() async throws {
    let kept = Mutex<Data?>(nil)
    let echo = try await echo(
      keeping: ListKeeping(
        read: { kept.withLock { $0.map { .found($0) } ?? .absent } },
        write: { data throws(LinkError) in
          guard kept.withLock({ $0 }) == nil else {
            throw .pairedMacsUnsaved
          }
          kept.withLock { $0 = data }
        }
      )
    )
    echo.send(.letHear(key, false))
    #expect(isOn(echo) == [true, false, true])
    await echo.leaveSaves?.value
    #expect(isOn(echo) == [true, true, true])
  }

  // The app's state with one device paired, which may do everything here.
  private func echo(keeping: ListKeeping) async throws -> EchoController {
    let store = PairedMacsStore(keeping: keeping, seal: identity.seal)
    var phone = PairedMac(name: "phone", address: nil, key: key, mayConnectHere: true, mayControl: true)
    phone.mayHear = true
    phone.mayUnlock = true
    try await store.remember(phone)
    let echo = EchoController.keyed(store, preferences: preferences, identity: identity)
    await echo.refreshMacs()
    return echo
  }

  private func chips(_ echo: EchoController) -> [PairedMacState.Chip] {
    var session = SettingsSession()
    _ = session.turn(to: .macs)
    let handler = SettingsHandler.bare(preferences, echo: echo)
    let state = SettingsController.state(handler, session: session, pairCode: nil, left: .zero)
    guard case .macs(let page) = state.page else {
      return []
    }
    return page.macs.flatMap(\.chips)
  }

  private func isOn(_ echo: EchoController) -> [Bool] {
    chips(echo)
      .map(\.isOn)
  }
}
