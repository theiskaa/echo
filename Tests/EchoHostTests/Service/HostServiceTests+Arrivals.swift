import Foundation
import Testing

@testable import EchoHost

extension HostServiceTests {
  // A folder of Echo's for a test, with its arrivals and kept folders, and a drop the link cut held in the arrivals.
  private static func folders() throws -> (root: URL, arrivals: URL, kept: URL, held: URL) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let arrivals = root.appending(path: "Arriving", directoryHint: .isDirectory)
    let held = arrivals.appending(path: "Held", directoryHint: .isDirectory)
      .appending(path: "a.txt", directoryHint: .notDirectory)
    return (root, arrivals, root.appending(path: "Kept", directoryHint: .isDirectory), held)
  }

  private static func hold(_ held: URL) throws {
    try FileManager.default.createDirectory(at: held.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("a".utf8)
      .write(to: held)
  }

  @Test("a copy of Echo that launches while another runs leaves the drops that one holds for its next session")
  func launchLeavesHeldDrops() throws {
    let (root, arrivals, kept, held) = try Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let first = HostService.clearArrivals(arrivals, kept: kept)
    let running = HostService.clearArrivals(arrivals, kept: kept)
    _ = consume first
    try Self.hold(held)
    let launched = HostService.clearArrivals(arrivals, kept: kept)
    #expect(FileManager.default.fileExists(atPath: held.path(percentEncoded: false)))
    _ = consume launched
    _ = consume running
  }

  @Test("a copy of Echo that launches alone throws away what a copy before it left arriving")
  func launchClearsLeftovers() throws {
    let (root, arrivals, kept, held) = try Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let before = HostService.clearArrivals(arrivals, kept: kept)
    try Self.hold(held)
    _ = consume before
    let launched = HostService.clearArrivals(arrivals, kept: kept)
    #expect(!FileManager.default.fileExists(atPath: held.path(percentEncoded: false)))
    _ = consume launched
  }
}
