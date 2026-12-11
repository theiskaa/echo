import Testing

@testable import EchoUI

struct PreviewStatesMobileTests {
  @Test("every sample has a name of its own")
  func names() {
    let names = PreviewStates.mobileMains.map(\.name)
    #expect(Set(names).count == names.count)
  }

  @Test("a sample drawn for an iPhone names the iPhone, never an iPad, as the window there does")
  func drawnForTheDevice() {
    let samples = SampleDevice.$current.withValue(.iPhone) { PreviewStates.mobileMains }
    for sample in samples {
      let said = Self.words(in: sample.state)
      #expect(!said.contains { $0.contains("iPad") }, "\(sample.name)")
    }
    let named = samples.filter { sample in
      Self.words(in: sample.state)
        .contains { $0.contains("iPhone") }
    }
    let naming: Set = ["mac", "add-none", "code", "settings-general", "saving-warm", "cant-decode"]
    #expect(naming.isSubset(of: named.map(\.name)))
  }

  // Every word a value holds, however deep.
  private static func words(in value: Any) -> [String] {
    if let string = value as? String {
      return [string]
    }
    return Mirror(reflecting: value)
      .children
      .flatMap { words(in: $0.value) }
  }
}
