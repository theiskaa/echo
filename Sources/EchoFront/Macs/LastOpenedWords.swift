import Foundation

/// When a Mac was last opened from this device, as its page says it: today at a time, yesterday, a day this week, or a
/// date; or that it never was.
package enum LastOpenedWords {
  // The most days ago a day's name still says it, as within the week.
  private static let dayNamedWithin = 6

  /// The note.
  ///
  /// - Parameters:
  ///   - date: When it was last opened; nil if never.
  ///   - here: The device it would have been opened from.
  ///   - now: The time now.
  ///   - calendar: The calendar, its time zone and locale, the words are in.
  /// - Returns: The note.
  package static func note(_ date: Date?, here: Here, now: Date, calendar: Calendar) -> String {
    guard let date else {
      return MacWords.notOpened(here)
    }
    let locale = calendar.locale ?? .current
    if calendar.isDate(date, inSameDayAs: now) {
      var time = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar)
      time.timeZone = calendar.timeZone
      return MacWords.openedToday(date.formatted(time))
    }
    let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now))
    if days.day == 1 {
      return MacWords.openedYesterday
    }
    let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    if let day = days.day, day > 1, day <= dayNamedWithin {
      return MacWords.openedOn(date.formatted(style.weekday(.wide)))
    }
    let dayAndMonth = style.day()
      .month(.abbreviated)
    return MacWords.openedOn(date.formatted(dayAndMonth))
  }
}
