import EchoLink
import EchoTestSupport
import Testing

@testable import EchoFront

/// What one look may ask next, as its lists come and its asks are spent.
struct LookProgressTests {
  private static func found(_ prefix: String, _ count: Int) -> [FoundMac] {
    let numbers = 0..<count
    return numbers.map { FoundMac(name: "\(prefix)\($0)", address: "\(prefix)\($0)", online: true) }
  }

  // Every address the look asks from `directory` now, noting each as it goes.
  private static func askAll(_ progress: inout LookProgress, in directory: MacDirectory) -> [String] {
    var asks: [String] = []
    while let address = progress.nextAddress(in: directory) {
      progress.note(directory.ask(address))
      asks.append(address)
    }
    return asks
  }

  @Test("a look asks the paired Macs at once, and a list's Macs only once its list came")
  func listsOnceHeard() {
    let paired = PairedMac(name: "air", address: "air.local", key: KeyHash.sample("air"), mayConnectHere: true)
    let directory = MacDirectory(
      paired: [paired],
      onTailnet: Self.found("t", 1),
      onNetwork: Self.found("n", 1)
    )
    var progress = LookProgress()
    #expect(Self.askAll(&progress, in: directory) == ["air.local"])
    progress.heardTailnet()
    #expect(Self.askAll(&progress, in: directory) == ["t0"])
    progress.heardNetwork()
    #expect(Self.askAll(&progress, in: directory) == ["n0"])
    #expect(progress.asked == ["air.local", "t0", "n0"])
  }

  @Test("until this network's browse came a look spends only half its asks, and the rest once it came")
  func halfBeforeNetwork() {
    let directory = MacDirectory(onTailnet: Self.found("t", MacDirectory.othersAsked + 4))
    var progress = LookProgress()
    progress.heardTailnet()
    #expect(Self.askAll(&progress, in: directory).count == LookProgress.othersBeforeNetwork)
    progress.heardNetwork()
    #expect(Self.askAll(&progress, in: directory).count == MacDirectory.othersAsked - LookProgress.othersBeforeNetwork)
    #expect(progress.asked.count == MacDirectory.othersAsked)
  }

  @Test("an address noted as asked is not asked again, and a paired Mac's spends nothing")
  func notedOnce() {
    let paired = PairedMac(name: "air", address: "air.local", key: KeyHash.sample("air"), mayConnectHere: true)
    let directory = MacDirectory(paired: [paired], onTailnet: Self.found("t", MacDirectory.othersAsked))
    var progress = LookProgress()
    progress.heardTailnet()
    progress.heardNetwork()
    let asks = Self.askAll(&progress, in: directory)
    #expect(asks.first == "air.local")
    #expect(asks.count == MacDirectory.othersAsked + 1)
    #expect(progress.nextAddress(in: directory) == nil)
  }
}
