import Foundation
import Testing

@testable import EchoMac

@MainActor
struct ConfigurationTests {
  @Test("a copy run from where macOS moves a downloaded app is translocated, one in Applications isn't")
  func translocated() {
    let moved = URL(filePath: "/private/var/folders/x/AppTranslocation/1A2B/d/Echo.app", directoryHint: .isDirectory)
    let installed = URL(filePath: "/Applications/Echo.app", directoryHint: .isDirectory)
    #expect(Configuration.isTranslocated(moved))
    #expect(!Configuration.isTranslocated(installed))
  }

  @Test("a copy Echo reopened, or opened to finish an update, says so, and one the person opened doesn't")
  func reopened() {
    #expect(Configuration.isReopened(["Echo", Configuration.reopenArgument]))
    #expect(Configuration.isReopened(["Echo", Configuration.updateArgument, UUID().uuidString]))
    #expect(!Configuration.isReopened(["Echo"]))
  }
}
