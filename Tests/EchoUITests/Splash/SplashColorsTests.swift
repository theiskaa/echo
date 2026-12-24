import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct SplashColorsTests {
  @Test("the splash stands on a light ground in light and a dark one in dark, its mark the other way round")
  func followsTheAppearance() {
    for scheme in [ColorScheme.light, .dark] {
      #expect(isLight(Colors.splashMiddle, in: scheme) == (scheme == .light))
      #expect(isLight(Colors.splashEdge, in: scheme) == (scheme == .light))
      #expect(isLight(Colors.splashMark, in: scheme) == (scheme == .dark))
    }
  }

  #if os(macOS)
    @Test("iOS's launch screen is halfway between the splash's middle and its edge, in light and in dark")
    func launchScreen() throws {
      let file = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Apps/Mobile/Shell/Assets.xcassets/LaunchGround.colorset/Contents.json")
      let set = try JSONDecoder()
        .decode(ColorSet.self, from: Data(contentsOf: file))
      for scheme in [ColorScheme.light, .dark] {
        let entry = try #require(set.colors.first { ($0.appearances != nil) == (scheme == .dark) })
        let green = try #require(UInt8(entry.color.components.green.dropFirst(2), radix: 16))
        let middle = shade(Colors.splashMiddle, in: scheme)
        let edge = shade(Colors.splashEdge, in: scheme)
        #expect(abs(Double(green) - (middle + edge) / 2) <= 1)
      }
    }

    // What the shell's asset catalog keeps of a colour: its green, as both grounds are greys.
    private struct ColorSet: Decodable {
      struct Entry: Decodable {
        struct Shade: Decodable {
          struct Components: Decodable {
            let green: String
          }
          let components: Components
        }
        let appearances: [[String: String]]?
        let color: Shade
      }
      let colors: [Entry]
    }
  #endif

  private func isLight(_ color: Color, in scheme: ColorScheme) -> Bool {
    shade(color, in: scheme) > 128
  }

  // How much green it has in an appearance, from 0 to 255.
  private func shade(_ color: Color, in scheme: ColorScheme) -> Double {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    return Double(color.resolve(in: environment).green) * 255
  }
}
