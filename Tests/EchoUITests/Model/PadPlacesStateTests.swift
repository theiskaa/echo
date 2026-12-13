import Testing

@testable import EchoUI

struct PadPlacesStateTests {
  @Test("using the corner or the strip marks that one used and leaves the other and the side as they were")
  func using() {
    let left = PadPlacesState(leftHanded: true)
    #expect(left.using(.corner) == PadPlacesState(leftHanded: true, cornerUsed: true))
    #expect(left.using(.strip) == PadPlacesState(leftHanded: true, stripUsed: true))
    #expect(left.using(.pad) == left)
  }
}
