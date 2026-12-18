import Testing

@testable import EchoModel

#if canImport(AppKit)
  import AppKit
#endif

struct KeyRowSymbolsTests {
  @Test("More draws four squares and All Keys a list, two glyphs the system has, never the same one")
  func moreAndAllKeys() {
    #expect(KeyRowSymbols.more == "square.grid.2x2")
    #expect(KeyRowSymbols.allKeys == "list.bullet")
    #expect(KeyRowSymbols.more != KeyRowSymbols.allKeys)
    #if canImport(AppKit)
      for name in [KeyRowSymbols.more, KeyRowSymbols.allKeys] {
        #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil)
      }
    #endif
  }
}
