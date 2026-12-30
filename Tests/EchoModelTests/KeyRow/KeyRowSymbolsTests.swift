import Testing

@testable import EchoModel

#if canImport(AppKit)
  import AppKit
#endif

struct KeyRowSymbolsTests {
  @Test("More draws four squares and All Keys a list, never the same one, and the system has each, as the windows' two")
  func moreAndAllKeys() {
    #expect(KeyRowSymbols.more == "square.grid.2x2")
    #expect(KeyRowSymbols.allKeys == "list.bullet")
    #expect(KeyRowSymbols.more != KeyRowSymbols.allKeys)
    #if canImport(AppKit)
      for name in [KeyRowSymbols.more, KeyRowSymbols.allKeys, KeyRowSymbols.windows, KeyRowSymbols.lastWindow] {
        #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil)
      }
    #endif
  }
}
