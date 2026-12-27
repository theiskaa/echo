import EchoFront
import EchoHost
import EchoUI
import Foundation

/// The banner's state, from the shared Mac's.
enum BannerPresenter {
  /// A banner with nothing in it, before the first Mac connects.
  static let placeholder = BannerState(title: "", detail: "", stop: "")

  /// The banner, while a Mac is connected: what it does here, or what this Mac can't give it, with the step that
  /// fixes it, or what it last dropped here; and while it asks to hear this Mac, the question, with Don't Allow and
  /// Allow.
  ///
  /// - Parameters:
  ///   - host: The shared Mac's state.
  ///   - macOS: This Mac's macOS, which names the permissions.
  ///   - since: When the Mac came in.
  ///   - permissions: Where each permission stands.
  ///   - asked: The permissions the person asked to allow.
  ///   - reopening: Whether Echo is about to open again, reopening or closed for an update.
  ///   - looks: The names the person chose, which name the Mac by its key over its own.
  /// - Returns: What the banner draws, or nil while no Mac is connected.
  static func banner(
    _ host: HostState,
    on macOS: OperatingSystemVersion,
    since: Date,
    permissions: [Permission: Bool] = [:],
    asked: Set<Permission> = [],
    reopening: Bool = false,
    looks: MacLooks = MacLooks()
  ) -> BannerState? {
    guard let person = SharingPerson(host, since: since, looks: looks) else {
      return nil
    }
    var banner = session(person, on: macOS, transferred: host.transferred) { permission, line in
      let status = SettingsPresenter.status(
        permission,
        on: permissions[permission] ?? false,
        asked: asked.contains(permission),
        pictureBlocked: host.pictureBlocked,
        reopening: reopening
      )
      // Nothing is shared without Screen Recording; without Accessibility the Mac still watches.
      return BannerState.Fix(
        line: line,
        action: action(status, for: permission),
        isPrimary: permission == .screenRecording
      )
    }
    if let asking = host.askingToHear {
      banner.ask = BannerState.Ask(
        id: asking,
        line: BannerWords.asksToHear(ApprovalPresenter.shown(person.name)),
        deny: ApprovalWords.deny,
        allow: ApprovalWords.allow
      )
    }
    return banner
  }

  // What this Mac can't give the session with the step that fixes it, or what it last dropped, or what it does here.
  private static func session(
    _ person: SharingPerson,
    on macOS: OperatingSystemVersion,
    transferred: Transferred?,
    fix: (Permission, String) -> BannerState.Fix
  ) -> BannerState {
    switch (person.condition, transferred) {
    case (.unseen, _):
      BannerState(
        title: BannerWords.cantSeeScreen(person.name),
        detail: SharingWords.connected(since: person.since),
        stop: BannerWords.stop,
        fix: fix(.screenRecording, SharingWords.needsScreenRecording)
      )
    case (.watchingOnly, _):
      BannerState(
        title: BannerWords.connected(person.name),
        detail: SharingWords.watchingOnly(since: person.since),
        stop: BannerWords.stop,
        fix: fix(.accessibility, SharingWords.needsAccessibility(Permission.accessibility.title(on: macOS)))
      )
    case (_, let transferred?):
      BannerState(
        title: BannerWords.connected(person.name),
        detail: BannerWords.transferred(transferred.name, count: transferred.count, way: transferred.way),
        stop: BannerWords.stop,
        transfer: transferred.number
      )
    case (.controlling, nil):
      BannerState(
        title: BannerWords.connected(person.name),
        detail: BannerWords.controlling(since: person.since),
        stop: BannerWords.stop
      )
    case (.watching, nil):
      BannerState(
        title: BannerWords.connected(person.name),
        detail: BannerWords.watching(since: person.since),
        stop: BannerWords.stop
      )
    }
  }

  /// The banner's one step for a permission, as its row offers it: Allow…, or Reopen once Screen Recording was asked
  /// for, or is on and refused; none while Echo reopens. Accessibility on is seen by the session within a second, and
  /// the banner clears.
  ///
  /// - Parameters:
  ///   - status: Where the permission stands, as its row says.
  ///   - permission: The permission.
  /// - Returns: The button, or nil for none.
  static func action(_ status: PermissionRowState.Status, for permission: Permission) -> RowAction? {
    switch status {
    case .allow(let title):
      RowAction(title: title, event: .allow(permission.rawValue))
    case .reopen(let title, _):
      RowAction(title: title, event: .reopen)
    case .reopening, .on:
      nil
    }
  }
}
