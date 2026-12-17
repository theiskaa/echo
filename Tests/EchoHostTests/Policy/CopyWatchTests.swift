import Testing

@testable import EchoHost

struct CopyWatchTests {
  @Test("only an iPhone or iPad is sent each copy as it is made, never a Mac")
  func watches() {
    #expect(CopyWatch.watches(.iPhone))
    #expect(CopyWatch.watches(.iPad))
    #expect(!CopyWatch.watches(.mac))
  }

  @Test("the clipboard is read once its count stood still from one look to the next, and once for each count")
  func looked() {
    var watch = CopyWatch()
    let reads = [1, 1, 1, 2, 3, 3].map { watch.looked(at: $0) }
    #expect(reads == [false, true, false, false, false, true])
  }
}
