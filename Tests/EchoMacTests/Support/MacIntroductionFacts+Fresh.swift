import EchoLink
import EchoUI
import Foundation

@testable import EchoMac

extension MacIntroductionFacts {
  /// The introduction on a page, on a Mac with nothing paired, nothing found and Tailscale there.
  ///
  /// - Parameters:
  ///   - step: The page.
  ///   - shares: Whether the person chose to share this Mac.
  /// - Returns: What it draws from.
  static func fresh(at step: IntroductionStep, shares: Bool = true) -> MacIntroductionFacts {
    MacIntroductionFacts(
      step: step,
      hasChosen: true,
      shares: shares,
      macOS: OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0),
      directory: MacDirectory(),
      hasTailscale: true
    )
  }
}
