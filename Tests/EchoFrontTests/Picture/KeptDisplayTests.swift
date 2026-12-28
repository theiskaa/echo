import EchoWire
import Testing

@testable import EchoFront

struct KeptDisplayTests {
  private let kept = KeptDisplay(display(3, "Studio Display"))

  @Test("a kept display is found by its number and name, or by its name alone once the Mac numbers its displays anew")
  func found() {
    let dell = Self.display(1, "DELL")
    #expect(kept.find(in: [dell, Self.display(3, "Studio Display")])?.id == 3)
    #expect(kept.find(in: [dell, Self.display(7, "Studio Display")])?.id == 7)
    #expect(kept.find(in: [Self.display(7, "Studio Display"), Self.display(3, "Studio Display")])?.id == 3)
  }

  @Test("another display that took a kept one's number isn't it, nor is either of two with its name and new numbers")
  func notFound() {
    #expect(kept.find(in: [Self.display(1, "Built-in"), Self.display(3, "DELL")]) == nil)
    #expect(kept.find(in: [Self.display(7, "Studio Display"), Self.display(8, "Studio Display")]) == nil)
  }

  @Test("a display with no name, then or now, goes by its number alone")
  func unnamed() {
    #expect(kept.find(in: [Self.display(3, "")])?.id == 3)
    let unnamed = KeptDisplay(Self.display(3, ""))
    #expect(unnamed.find(in: [Self.display(3, "DELL")])?.id == 3)
    #expect(unnamed.find(in: [Self.display(7, "")]) == nil)
  }

  private static func display(_ id: UInt32, _ name: String) -> DisplayInfo {
    .retina(id: id, name: name, width: 2560, height: 1440)
  }
}
