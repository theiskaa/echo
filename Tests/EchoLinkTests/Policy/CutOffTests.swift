import EchoWire
import Testing

@testable import EchoLink

struct CutOffTests {
  @Test("q with control and command locks the Mac, and with shift and command, option too or not, logs out")
  func chords() {
    #expect(CutOff.withQ([.control, .command]) == .locks)
    #expect(CutOff.withQ([.shift, .command]) == .logsOut)
    #expect(CutOff.withQ([.option, .shift, .command]) == .logsOut)
  }

  @Test("caps lock and fn change nothing, and every other chord cuts nothing off")
  func everyOtherChord() {
    let cutting: Set<UInt8> = [
      Modifiers([.control, .command]).rawValue, Modifiers([.shift, .command]).rawValue,
      Modifiers([.option, .shift, .command]).rawValue,
    ]
    for bits in 0..<16 {
      let chord = Modifiers(rawValue: UInt8(bits))
      for extra in [[], .capsLock, .function, [.capsLock, .function]] as [Modifiers] {
        #expect((CutOff.withQ(chord.union(extra)) != nil) == cutting.contains(chord.rawValue))
        #expect(CutOff.withQ(chord.union(extra)) == CutOff.withQ(chord))
      }
    }
  }
}
