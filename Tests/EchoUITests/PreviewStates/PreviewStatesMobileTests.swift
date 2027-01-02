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
    let samples = SampleDevice.$current.withValue(.iPhone) {
      PreviewStates.mobileMains.map { (name: $0.name, words: Self.words(in: $0.state)) }
    }
    for sample in samples {
      // The Mac's own menu item names both devices, whichever is in hand.
      let said = sample.words
        .map { $0.replacing("Pair iPhone or iPad", with: "") }
      #expect(!said.contains { $0.contains("iPad") }, "\(sample.name)")
    }
    let named = samples.filter { sample in
      sample.words.contains { $0.contains("iPhone") }
    }
    let naming: Set = ["mac", "add-none", "code", "settings", "saving-warm", "cant-decode"]
    #expect(naming.isSubset(of: named.map(\.name)))
  }

  @Test("a sample with no menu bar has the View menu's own items, an iPad's the keys row's and the way to point")
  func viewMenu() throws {
    let iPhone = try #require(SampleDevice.$current.withValue(.iPhone) { PreviewStates.mobileViewMenu.windowItems })
    let iPad = try #require(PreviewStates.mobileViewMenu.windowItems)
    #expect(iPhone.keyboard != nil)
    #expect(iPhone.mac != nil)
    #expect(iPad.keyboard == nil)
    #expect(iPad.mac == nil)
    #expect(iPad.pointing?.title == "Use Trackpad")
  }

  @Test("a sample's keys row stands in a place laid out by its own keys, as the app's does")
  func rowPlace() {
    // In full screen the keys stand at its sides, and not in the row's place.
    for sample in PreviewStates.mobileMains where sample.state.fullScreen == nil && sample.state.keys != nil {
      #expect(sample.state.keys?.cards == sample.state.picture?.rowCards, "\(sample.name)")
    }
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
