import os

nonisolated enum Log {
  static let stage = Logger(subsystem: "dev.theiskaa.echo", category: "stage")
  static let saving = Logger(subsystem: "dev.theiskaa.echo", category: "saving")
  static let zoom = Logger(subsystem: "dev.theiskaa.echo", category: "zoom")
  static let input = Logger(subsystem: "dev.theiskaa.echo", category: "input")
  static let signposter = OSSignposter(subsystem: "dev.theiskaa.echo", category: .pointsOfInterest)
}
