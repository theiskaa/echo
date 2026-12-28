import Foundation

/// What staging an update asks of macOS's own tools. The tests hand in their own.
nonisolated struct StagingTools: Sendable {
  /// Checks that Gatekeeper lets a disk image open.
  let assessImage: @Sendable (URL) async throws(UpdateFailure) -> Void
  /// Mounts a disk image, returning where, and what ejects it.
  let mount: @Sendable (URL) async throws(UpdateFailure) -> (at: URL, eject: @Sendable () async -> Void)
  /// Copies an app, with everything macOS keeps beside its files.
  let copy: @Sendable (_ app: URL, _ copy: URL) async throws(UpdateFailure) -> Void
  /// Checks that an app is Echo, signed by us, and the release staged.
  let verify: @Sendable (URL) async throws(UpdateFailure) -> Void
  /// Checks that Gatekeeper lets an app run.
  let assess: @Sendable (URL) async throws(UpdateFailure) -> Void
  /// Takes off an app what marks it as downloaded.
  let unquarantine: @Sendable (URL) async throws(UpdateFailure) -> Void

  /// macOS's tools, checking for `release` from `source`.
  ///
  /// - Parameters:
  ///   - release: The release the feed signed.
  ///   - source: The feed and signature it came from.
  /// - Returns: The tools.
  static func live(release: UpdateRelease, source: UpdateSource) -> Self {
    Self(
      assessImage: { image throws(UpdateFailure) in try await CodeCheck.assessImage(image) },
      mount: { image throws(UpdateFailure) in
        let mounted = try await DiskImage.attach(image)
        return (mounted.mount, { await mounted.detach() })
      },
      copy: { app, copy throws(UpdateFailure) in
        try await ChildProcess.run("/usr/bin/ditto", [app.path, copy.path], failing: .save)
      },
      verify: { app throws(UpdateFailure) in try await source.verify(app: app, as: release) },
      assess: { app throws(UpdateFailure) in try await CodeCheck.assess(app) },
      unquarantine: { app throws(UpdateFailure) in
        try await ChildProcess.run(
          "/usr/bin/xattr",
          ["-d", "-r", "-s", "com.apple.quarantine", app.path],
          failing: .save
        )
      }
    )
  }
}
