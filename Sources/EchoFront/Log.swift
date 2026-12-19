import os

enum Log {
  static let finding = Logger(subsystem: "dev.theiskaa.echo", category: "finding")
  static let saving = Logger(subsystem: "dev.theiskaa.echo", category: "saving")
}
