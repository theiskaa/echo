import EchoTestSupport
import Foundation
import Testing

@testable import EchoMac

struct StagedUpdateTests {
  @Test("Echo updates itself only as an app it can write, in a folder it can write, and never from a translocated copy")
  func canInstall() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    defer {
      try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
      try? FileManager.default.removeItem(at: folder)
    }
    let app = folder.appending(path: "Echo.app", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: app, withIntermediateDirectories: false)
    #expect(StagedUpdate.canInstall(at: app))
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: app.path)
    #expect(!StagedUpdate.canInstall(at: app))
    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: app.path)
    try FileManager.default.createDirectory(at: folder.appending(path: "Echo"), withIntermediateDirectories: false)
    #expect(!StagedUpdate.canInstall(at: folder.appending(path: "Echo")))
    let moved = folder.appending(path: "AppTranslocation", directoryHint: .isDirectory)
    let translocated = moved.appending(path: "Echo.app")
    try FileManager.default.createDirectory(at: translocated, withIntermediateDirectories: true)
    #expect(!StagedUpdate.canInstall(at: translocated))
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
    #expect(!StagedUpdate.canInstall(at: app))
  }

  @Test("a copy stops being quarantined only after every other step, each check among them")
  func quarantineLast() async throws {
    let staging = try await stage()
    #expect(staging.failure == nil)
    #expect(Set(staging.steps) == Set(Step.allCases))
    #expect(staging.steps.firstIndex(of: .unquarantine) == staging.steps.count - 1)
  }

  @Test(
    "a step that fails ends the staging there, with no folder and no mounted image left",
    arguments: Step.allCases.filter { $0 != .eject }
  )
  func failureLeavesNothing(_ failing: Step) async throws {
    let staging = try await stage(failing: failing)
    #expect(staging.failure == .invalid)
    #expect(staging.steps.last { $0 != .eject } == failing)
    #expect(staging.steps.contains(.eject) == ![.assessImage, .mount].contains(failing))
    #expect(staging.left == ["Echo.app"])
  }

  @Test("an image with a link in place of Echo is refused, never copied, and ejected")
  func linkRefused() async throws {
    let staging = try await stage(linked: true)
    #expect(staging.failure == .invalid)
    #expect(staging.steps == [.assessImage, .mount, .eject])
    #expect(staging.left == ["Echo.app"])
  }

  /// What staging does with macOS's tools.
  enum Step: CaseIterable {
    case assessImage
    case mount
    case copy
    case eject
    case verify
    case assess
    case unquarantine
  }

  // Stages an image holding Echo, or a link in its place, with tools that keep each step and fail at `failing`: the
  // steps taken, why it failed if it did, and what was left where Echo is installed.
  private func stage(
    linked: Bool = false,
    failing: Step? = nil
  ) async throws -> (steps: [Step], failure: UpdateFailure?, left: [String]) {
    let manager = FileManager.default
    let root = manager.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? manager.removeItem(at: root) }
    let folder = root.appending(path: "Applications", directoryHint: .isDirectory)
    let installed = folder.appending(path: "Echo.app", directoryHint: .isDirectory)
    try manager.createDirectory(at: installed, withIntermediateDirectories: true)
    let mount = root.appending(path: "mount", directoryHint: .isDirectory)
    let app = mount.appending(path: "Echo.app")
    try manager.createDirectory(at: linked ? mount : app, withIntermediateDirectories: true)
    if linked {
      try manager.createSymbolicLink(at: app, withDestinationURL: installed)
    }
    let steps = Recorder<Step>()
    let take: @Sendable (Step) throws(UpdateFailure) -> Void = { step throws(UpdateFailure) in
      steps.record(step)
      if step == failing {
        throw .invalid
      }
    }
    let tools = StagingTools(
      assessImage: { _ throws(UpdateFailure) in try take(.assessImage) },
      mount: { _ throws(UpdateFailure) in
        try take(.mount)
        return (mount, { steps.record(.eject) })
      },
      copy: { app, copy throws(UpdateFailure) in
        try take(.copy)
        do { try FileManager.default.copyItem(at: app, to: copy) } catch { throw .save }
      },
      verify: { _ throws(UpdateFailure) in try take(.verify) },
      assess: { _ throws(UpdateFailure) in try take(.assess) },
      unquarantine: { _ throws(UpdateFailure) in try take(.unquarantine) }
    )
    var failure: UpdateFailure?
    do throws(UpdateFailure) {
      _ = try await StagedUpdate.prepare(
        image: root.appending(path: "Echo.dmg"),
        installed: installed,
        previousBuild: "10",
        with: tools
      )
    } catch {
      failure = error
    }
    return (steps.all, failure, try manager.contentsOfDirectory(atPath: folder.path))
  }
}
