import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileConfigurationTests {
  @Test("values kept in the defaults ask for nothing, as only the launch's arguments are read")
  func keptValuesAskNothing() throws {
    let suite = try TestDefaults()
    let kept = ["sample": "mac", "scan": "code", "holdScan": "3", "saving": "cap15", "glance": "recent"]
    for (key, value) in kept {
      suite.defaults.set(value, forKey: key)
    }
    suite.defaults.set("5", forKey: "speakerProbe")
    let configuration = MobileConfiguration(
      version: ("1.0", "7"),
      arguments: suite.defaults.volatileDomain(forName: UserDefaults.argumentDomain)
    )
    #expect(configuration.sample == nil)
    #expect(configuration.scan == nil)
    #expect(configuration.saving == nil)
    #expect(configuration.glance == nil)
    #expect(configuration.speakerProbe == nil)
  }

  @Test("the first window takes the launch's splash, Mac and speaker check, and a window made again later has none")
  func takenOnce() {
    var configuration = MobileConfiguration(
      version: ("1.0", "7"),
      arguments: ["glance": "recent", "speakerProbe": "5"]
    )
    #expect(configuration.splash.take() == true)
    #expect(configuration.glance.take()?.ask == .recent)
    #expect(configuration.speakerProbe.take()?.seconds == 5)
    #expect(configuration.splash == nil)
    #expect(configuration.glance.take() == nil)
    #expect(configuration.speakerProbe.take() == nil)
  }
}
