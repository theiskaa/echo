import EchoWire
import Foundation
import Testing

/// The wire version the app's Info.plist says, which a release's feed is made from without running the app, so an
/// update that changes how devices talk can say so before it installs.
struct WireVersionPlistTests {
  @Test("the app's Info.plist says the version of the wire this build speaks")
  func saysCurrent() throws {
    let plist = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appending(path: "Resources/Info.plist")
    let data = try Data(contentsOf: plist)
    let info = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    #expect(info["EchoWireVersion"] as? Int == Int(WireVersion.current))
  }
}
