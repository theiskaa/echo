import Foundation
import Testing

@testable import EchoFront

@MainActor
struct LastOpenedWordsTests {
  private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    calendar.locale = Locale(identifier: "en_GB")
    return calendar
  }()

  // Friday 4 December 2026, 22:00 UTC.
  private let now = Date(timeIntervalSince1970: 1_796_421_600)

  private func note(hoursAgo: Double?) -> String {
    LastOpenedWords.note(hoursAgo.map { now.addingTimeInterval(-$0 * 3600) }, here: .mac, now: now, calendar: calendar)
  }

  @Test("a Mac opened today says the time, yesterday says so, this week says the day, and older says the date")
  func words() {
    #expect(note(hoursAgo: 1) == MacWords.openedToday("21:00"))
    #expect(note(hoursAgo: 24) == MacWords.openedYesterday)
    #expect(note(hoursAgo: 72) == MacWords.openedOn("Tuesday"))
    #expect(note(hoursAgo: 24 * 30) == MacWords.openedOn("4 Nov"))
  }
}
