import Testing

@testable import EchoMobile

@MainActor
struct SpeakerProbeLaunchTests {
  @Test("a launch checks the speaker for a whole number of seconds above zero, and for nothing else")
  func seconds() {
    #expect(SpeakerProbeLaunch(arguments: ["speakerProbe": "5"])?.seconds == 5)
    #expect(SpeakerProbeLaunch(arguments: [:]) == nil)
    #expect(SpeakerProbeLaunch(arguments: ["speakerProbe": "0"]) == nil)
    #expect(SpeakerProbeLaunch(arguments: ["speakerProbe": "-3"]) == nil)
    #expect(SpeakerProbeLaunch(arguments: ["speakerProbe": "2.5"]) == nil)
    #expect(SpeakerProbeLaunch(arguments: ["speakerProbe": 5]) == nil)
  }
}
