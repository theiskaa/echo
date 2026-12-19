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

  @Test("a launch draws a sample only when it names one, and a width or shape that is no number is left out")
  func arguments() {
    #expect(SampleLaunch(arguments: ["width": "500"]) == nil)
    let sample = SampleLaunch(arguments: ["sample": "mac", "width": "wide", "shape": "tall", "zoomToType": "NO"])
    #expect(sample?.name == "mac")
    #expect(sample?.width == nil)
    #expect(sample?.shape == nil)
    #expect(sample?.zoomsToType == false)
    #expect(SampleLaunch(arguments: ["sample": "mac", "width": "500"])?.width == 500)
    #expect(SampleLaunch(arguments: ["sample": "mac"])?.zoomsToType == true)
  }
}
