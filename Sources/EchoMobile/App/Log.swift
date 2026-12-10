import os

nonisolated enum Log {
  static let stage = Logger(subsystem: "dev.theiskaa.echo", category: "stage")
  static let saving = Logger(subsystem: "dev.theiskaa.echo", category: "saving")
}
