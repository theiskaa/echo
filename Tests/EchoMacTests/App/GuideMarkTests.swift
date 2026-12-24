import Foundation
import Testing

@testable import EchoMac

@MainActor
struct GuideMarkTests {
  private let written = Date(timeIntervalSinceReferenceDate: 1000)

  @Test("a guide cut short by reopening is picked up within ten minutes, not after")
  func resumes() {
    let mark = GuideMark(permission: .screenRecording, origin: .introduction, dropped: true, at: written)
    #expect(mark.resumes(now: written.addingTimeInterval(5)))
    #expect(mark.resumes(now: written.addingTimeInterval(599)))
    #expect(!mark.resumes(now: written.addingTimeInterval(600)))
    #expect(!mark.resumes(now: written.addingTimeInterval(-60)))
  }

  @Test("the introduction guides Screen Recording only while this Mac is shared; Settings and the main window, both")
  func needs() {
    #expect(GuideMark.Origin.introduction.needs(sharing: false) == [.accessibility])
    #expect(GuideMark.Origin.introduction.needs(sharing: true) == [.accessibility, .screenRecording])
    #expect(GuideMark.Origin.settings.needs(sharing: false) == [.accessibility, .screenRecording])
    #expect(GuideMark.Origin.main.needs(sharing: true) == [.accessibility, .screenRecording])
  }

  @Test("from the introduction a Mac chosen to be shared is guided as one while its sharing can't start")
  func countsAsShared() {
    #expect(GuideMark.Origin.introduction.counts(chosen: true, running: false))
    #expect(!GuideMark.Origin.settings.counts(chosen: true, running: false))
  }

  @Test("the banner's Allow… comes back to the introduction while a page of it shows, and to Settings after it")
  func banner() {
    #expect(GuideMark.Origin.banner(introducing: true) == .introduction)
    #expect(GuideMark.Origin.banner(introducing: false) == .settings)
  }
}
