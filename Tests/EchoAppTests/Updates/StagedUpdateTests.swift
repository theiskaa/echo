import Foundation
import Testing

@testable import EchoApp

struct StagedUpdateTests {
  @Test("Echo updates itself only as an app, in a folder this account can write, and never from a translocated copy")
  func canInstall() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer {
      try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
      try? FileManager.default.removeItem(at: folder)
    }
    #expect(StagedUpdate.canInstall(at: folder.appending(path: "Echo.app")))
    #expect(!StagedUpdate.canInstall(at: folder.appending(path: "Echo")))
    let moved = folder.appending(path: "AppTranslocation", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: moved, withIntermediateDirectories: false)
    #expect(!StagedUpdate.canInstall(at: moved.appending(path: "Echo.app")))
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
    #expect(!StagedUpdate.canInstall(at: folder.appending(path: "Echo.app")))
  }
}
