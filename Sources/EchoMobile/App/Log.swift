import os

nonisolated enum Log {
  static let stage = Logger(subsystem: "dev.theiskaa.echo", category: "stage")
  static let saving = Logger(subsystem: "dev.theiskaa.echo", category: "saving")
  static let zoom = Logger(subsystem: "dev.theiskaa.echo", category: "zoom")
  static let scan = Logger(subsystem: "dev.theiskaa.echo", category: "scan")
  static let finding = Logger(subsystem: "dev.theiskaa.echo", category: "finding")
  static let sound = Logger(subsystem: "dev.theiskaa.echo", category: "sound")
  static let talk = Logger(subsystem: "dev.theiskaa.echo", category: "talk")
  static let signposter = OSSignposter(subsystem: "dev.theiskaa.echo", category: .pointsOfInterest)
}
