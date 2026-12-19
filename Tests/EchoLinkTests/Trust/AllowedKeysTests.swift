import EchoTestSupport
import Testing

@testable import EchoLink

struct AllowedKeysTests {
  private static let home = KeyHash.sample("home")
  private static let studio = KeyHash.sample("studio")

  @Test("the keys allowed here follow the list as this copy of Echo changes it")
  func followsChanges() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    #expect(!store.allowedHere.contains(Self.home))
    try await store.remember(PairedMac(name: "Home", address: nil, key: Self.home, mayConnectHere: true))
    try await store.remember(
      PairedMac(name: "Studio", address: "studio.local", key: Self.studio, mayConnectHere: false)
    )
    #expect(store.allowedHere.contains(Self.home))
    #expect(!store.allowedHere.contains(Self.studio))
    try await store.stopAllowing(Self.home)
    #expect(!store.allowedHere.contains(Self.home))
  }

  @Test(
    "the keys allowed here are the list's read at launch, still so once another copy saves, until this copy reads it"
  )
  func followsOtherCopies() async throws {
    let keeping = ListKeeping.unsaved()
    let seal = TestSeal.make()
    let other = PairedMacsStore(keeping: keeping, seal: seal)
    try await other.remember(PairedMac(name: "Home", address: nil, key: Self.home, mayConnectHere: true))
    let store = PairedMacsStore(keeping: keeping, seal: seal)
    #expect(store.allowedHere.contains(Self.home))
    try await other.stopAllowing(Self.home)
    #expect(store.allowedHere.contains(Self.home))
    #expect(await store.confirmed(Self.home)?.mayConnectHere != true)
    #expect(!store.allowedHere.contains(Self.home))
  }
}
