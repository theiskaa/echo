import Foundation
import Testing

@testable import EchoMobile

struct StageKeyHoldersTests {
  private let old = NSObject()
  private let new = NSObject()

  @Test("no stage in a window has no keys")
  func none() {
    #expect(!StageKeyHolders().hasKeys)
  }

  @Test("a stage in a key window has the keys")
  func one() {
    var holders = StageKeyHolders()
    holders.report(ObjectIdentifier(old), hasKeys: true)
    #expect(holders.hasKeys)
  }

  @Test("the old stage leaving its window after the new one entered keeps the keys")
  func rebuiltKeeps() {
    var holders = StageKeyHolders()
    holders.report(ObjectIdentifier(old), hasKeys: true)
    holders.report(ObjectIdentifier(new), hasKeys: true)
    holders.report(ObjectIdentifier(old), hasKeys: nil)
    #expect(holders.hasKeys)
  }

  @Test("the old stage leaving its window before the new one enters gives the keys back once it has")
  func rebuiltInOrder() {
    var holders = StageKeyHolders()
    holders.report(ObjectIdentifier(old), hasKeys: true)
    holders.report(ObjectIdentifier(old), hasKeys: nil)
    #expect(!holders.hasKeys)
    holders.report(ObjectIdentifier(new), hasKeys: true)
    #expect(holders.hasKeys)
  }

  @Test("the last stage leaving its window takes the keys with it")
  func lastLeaves() {
    var holders = StageKeyHolders()
    holders.report(ObjectIdentifier(old), hasKeys: true)
    holders.report(ObjectIdentifier(old), hasKeys: nil)
    #expect(!holders.hasKeys)
  }

  @Test("a stage whose window loses the key gives them up")
  func loses() {
    var holders = StageKeyHolders()
    holders.report(ObjectIdentifier(old), hasKeys: true)
    holders.report(ObjectIdentifier(old), hasKeys: false)
    #expect(!holders.hasKeys)
  }
}
