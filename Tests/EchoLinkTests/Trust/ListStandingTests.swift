import Foundation
import Testing

@testable import EchoLink

/// What the paired-list store goes by after each kind of read.
struct ListStandingTests {
  private let macs = PairedMacs([
    PairedMac(name: "work", address: "work", key: KeyHash(bytes: Data(repeating: 1, count: 32)), mayConnectHere: true)
  ])

  @Test("a list read is gone by at its own serial, and may be saved on")
  func listRead() {
    let standing = ListStanding(start: .list(macs, serial: 4), latest: 3, lossStands: true)
    #expect(standing.list == macs)
    #expect(standing.serial == 4)
    #expect(standing.isNewest)
  }

  @Test("no list ever saved is no Macs at the newest serial, and may be saved on")
  func empty() {
    let standing = ListStanding(start: .empty, latest: 0, lossStands: false)
    #expect(standing.list == PairedMacs())
    #expect(standing.serial == 0)
    #expect(standing.isNewest)
  }

  @Test("a list the Keychain can't confirm is no Macs at no serial, and nothing is saved on it")
  func unconfirmed() {
    let standing = ListStanding(start: .unconfirmed, latest: 3, lossStands: true)
    #expect(standing.list == PairedMacs())
    #expect(standing.serial == nil)
    #expect(!standing.isNewest)
  }

  @Test("a loss that stands may be saved over at the newest serial, and one found since may not")
  func lost() {
    let stands = ListStanding(start: .lost(.missing), latest: 3, lossStands: true)
    #expect(stands.list == PairedMacs())
    #expect(stands.serial == 3)
    #expect(stands.isNewest)
    let since = ListStanding(start: .lost(.damaged), latest: 3, lossStands: false)
    #expect(since.list == PairedMacs())
    #expect(since.serial == nil)
    #expect(!since.isNewest)
  }
}
