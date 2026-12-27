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

  private func value(hoursAgo: Double?) -> String {
    LastOpenedWords.value(hoursAgo.map { now.addingTimeInterval(-$0 * 3600) }, now: now, calendar: calendar)
  }

  private func short(hoursAgo: Double) -> String {
    LastOpenedWords.short(now.addingTimeInterval(-hoursAgo * 3600), now: now, calendar: calendar)
  }

  @Test("a Mac opened today says the time, yesterday says so, this week says the day, and older says the date")
  func words() {
    #expect(note(hoursAgo: 1) == "Last opened today at 21:00")
    #expect(note(hoursAgo: 24) == "Last opened yesterday")
    #expect(note(hoursAgo: 72) == "Last opened on Tuesday")
    #expect(note(hoursAgo: 24 * 30) == "Last opened on 4 Nov")
    #expect(note(hoursAgo: nil) == "Not opened from this Mac yet")
  }

  @Test("opened today, the facts say the time")
  func valueToday() {
    #expect(value(hoursAgo: 1) == "Today at 21:00")
  }

  @Test("opened yesterday, they say so")
  func valueYesterday() {
    #expect(value(hoursAgo: 24) == "Yesterday")
  }

  @Test("opened this week, they name the day")
  func valueThisWeek() {
    #expect(value(hoursAgo: 72) == "Tuesday")
  }

  @Test("opened before that, they give the date")
  func valueOlder() {
    #expect(value(hoursAgo: 24 * 30) == "4 Nov")
  }

  @Test("opened in an earlier year, the date says which")
  func earlierYear() {
    #expect(value(hoursAgo: 24 * 366) == "3 Dec 2025")
    #expect(note(hoursAgo: 24 * 366) == "Last opened on 3 Dec 2025")
    #expect(short(hoursAgo: 24 * 366) == "opened 3 Dec 2025")
  }

  @Test("never opened, they say not yet")
  func valueNever() {
    #expect(value(hoursAgo: nil) == "Not yet")
  }

  @Test("a row says minutes and hours the same day, then the day, a number never parted from its unit")
  func shortWords() {
    #expect(short(hoursAgo: 20.0 / 3600) == "opened just now")
    #expect(short(hoursAgo: 25.0 / 60) == "opened 25\u{00A0}min ago")
    #expect(short(hoursAgo: 2 + 10.0 / 60) == "opened 2\u{00A0}h ago")
    #expect(short(hoursAgo: 24) == "opened yesterday")
    #expect(short(hoursAgo: 72) == "opened Tuesday")
    #expect(short(hoursAgo: 24 * 30) == "opened 4 Nov")
  }
}
