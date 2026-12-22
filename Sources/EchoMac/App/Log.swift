import os

nonisolated enum Log {
  static let input = Logger(subsystem: "dev.theiskaa.echo", category: "input")
  static let loginItem = Logger(subsystem: "dev.theiskaa.echo", category: "login item")
  static let preferences = Logger(subsystem: "dev.theiskaa.echo", category: "preferences")
  static let sharing = Logger(subsystem: "dev.theiskaa.echo", category: "sharing")
  static let updates = Logger(subsystem: "dev.theiskaa.echo", category: "updates")
  static let viewing = Logger(subsystem: "dev.theiskaa.echo", category: "viewing")
}
