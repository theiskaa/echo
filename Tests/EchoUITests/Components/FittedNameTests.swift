#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct FittedNameTests {
    private static let fonts = [Font.system(size: 20), .system(size: 15)]

    private static func height(in width: CGFloat, textSize: DynamicTypeSize = .large) -> CGFloat {
      let name = FittedName(name: "Everly’s MacBook Pro", fonts: fonts)
        .dynamicTypeSize(textSize)
      let size = NSHostingController(rootView: name)
        .sizeThatFits(in: CGSize(width: width, height: 1000))
      return size.height
    }

    @Test("a name too long for its line goes a step smaller first, and only then takes a second line")
    func steps() {
      let whole = Self.height(in: 400)
      let smaller = Self.height(in: 170)
      let two = Self.height(in: 110)
      #expect(smaller < whole)
      #expect(two == smaller * 2)
    }

    @Test("where text is at an accessibility size a name takes every line it needs, at its first size")
    func wrapsWhole() {
      let line = Self.height(in: 400, textSize: .accessibility5)
      #expect(line == Self.height(in: 400))
      #expect(Self.height(in: 85, textSize: .accessibility5) == line * 3)
    }
  }
#endif
