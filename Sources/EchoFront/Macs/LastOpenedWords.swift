import Foundation

/// When a Mac was last opened from this device, as its page says it: today at a time, yesterday, a day this week, or a
/// date; or that it never was. A sentence under Open, a value beside "Last opened", or two words after a row's state.
package enum LastOpenedWords {
  // When it was last opened, against now.
  private enum Day {
    case today(time: String)
    case yesterday
    /// A day of the week past, or a date before that, with its year when that isn't this one.
    case named(String)
  }

  // The most days ago a day's name still says it, as within the week.
  private static let dayNamedWithin = 6
  private static let secondsInMinute: TimeInterval = 60
  private static let minutesInHour = 60

  /// The note.
  ///
  /// - Parameters:
  ///   - date: When it was last opened; nil if never.
  ///   - here: The device it would have been opened from.
  ///   - now: The time now.
  ///   - calendar: The calendar, its time zone and locale, the words are in.
  /// - Returns: The note.
  static func note(_ date: Date?, here: Here, now: Date, calendar: Calendar) -> String {
    guard let date else {
      return MacWords.notOpened(here)
    }
    switch day(date, now: now, calendar: calendar) {
    case .today(let time): return MacWords.openedToday(time)
    case .yesterday: return MacWords.openedYesterday
    case .named(let day): return MacWords.openedOn(day)
    }
  }

  /// What stands beside "Last opened" among a Mac's facts: "Today at 15:39", "Yesterday", "Tuesday", "3 Dec", or
  /// "Not yet".
  ///
  /// - Parameters:
  ///   - date: When it was last opened; nil if never.
  ///   - now: The time now.
  ///   - calendar: The calendar, its time zone and locale, the words are in.
  /// - Returns: The value.
  package static func value(_ date: Date?, now: Date, calendar: Calendar) -> String {
    guard let date else {
      return MacWords.notYet
    }
    switch day(date, now: now, calendar: calendar) {
    case .today(let time): return MacWords.todayAt(time)
    case .yesterday: return MacWords.yesterday
    case .named(let day): return day
    }
  }

  /// What a row says after its state: "opened just now", "opened 25 min ago", "opened 2 h ago" the same day, then
  /// "opened yesterday", "opened Tuesday", "opened 3 Dec". A number and its unit never part at a wrap.
  ///
  /// - Parameters:
  ///   - date: When it was last opened.
  ///   - now: The time now.
  ///   - calendar: The calendar, its time zone and locale, the words are in.
  /// - Returns: The words.
  package static func short(_ date: Date, now: Date, calendar: Calendar) -> String {
    switch day(date, now: now, calendar: calendar) {
    case .today: opened(minutesAgo: max(0, Int(now.timeIntervalSince(date) / secondsInMinute)))
    case .yesterday: MacWords.openedYesterdayShort
    case .named(let day): MacWords.opened(day)
    }
  }

  private static func opened(minutesAgo minutes: Int) -> String {
    if minutes < 1 {
      return MacWords.openedJustNow
    }
    if minutes < minutesInHour {
      return MacWords.opened(minutesAgo: minutes)
    }
    return MacWords.opened(hoursAgo: minutes / minutesInHour)
  }

  private static func day(_ date: Date, now: Date, calendar: Calendar) -> Day {
    let locale = calendar.locale ?? .current
    if calendar.isDate(date, inSameDayAs: now) {
      var time = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar)
      time.timeZone = calendar.timeZone
      return .today(time: date.formatted(time))
    }
    let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now))
    if days.day == 1 {
      return .yesterday
    }
    let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    if let day = days.day, day > 1, day <= dayNamedWithin {
      return .named(date.formatted(style.weekday(.wide)))
    }
    let dayAndMonth = style.day()
      .month(.abbreviated)
    let isThisYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
    return .named(date.formatted(isThisYear ? dayAndMonth : dayAndMonth.year()))
  }
}
