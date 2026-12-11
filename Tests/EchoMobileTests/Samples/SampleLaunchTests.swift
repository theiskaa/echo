import CoreGraphics
import Testing

@testable import EchoMobile

@MainActor
struct SampleLaunchTests {
  @Test("a sample's Mac screen takes its shape as its width to its height, or as the one over the other")
  func shape() {
    #expect(SampleLaunch.screen(shaped: "16:10") == CGSize(width: 1600, height: 1000))
    #expect(SampleLaunch.screen(shaped: "9:16") == CGSize(width: 563, height: 1000))
    #expect(SampleLaunch.screen(shaped: "1.54") == CGSize(width: 1540, height: 1000))
    #expect(SampleLaunch.screen(shaped: "wide") == nil)
    #expect(SampleLaunch.screen(shaped: "16:") == nil)
    #expect(SampleLaunch.screen(shaped: "16:0") == nil)
  }
}
