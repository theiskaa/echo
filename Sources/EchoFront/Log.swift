import os

enum Log {
  static let finding = Logger(subsystem: "dev.theiskaa.echo", category: "finding")
  static let picture = Logger(subsystem: "dev.theiskaa.echo", category: "picture")
  static let preferences = Logger(subsystem: "dev.theiskaa.echo", category: "preferences")
  static let saving = Logger(subsystem: "dev.theiskaa.echo", category: "saving")
}
