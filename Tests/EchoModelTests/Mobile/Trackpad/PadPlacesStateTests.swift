import Testing

@testable import EchoModel

struct PadPlacesStateTests {
  @Test("using the corner marks it used and leaves the side as it was, and the rest of the pad changes nothing")
  func using() {
    let left = PadPlacesState(leftHanded: true)
    #expect(left.using(.corner) == PadPlacesState(leftHanded: true, cornerUsed: true))
    #expect(left.using(.pad) == left)
  }
}
