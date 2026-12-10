import AppKit

extension SystemOpening {
  /// Through `NSWorkspace`'s public call to open an app, which needs no shortcut and can't type into the app in front.
  static let live = SystemOpening { @MainActor app in
    do {
      _ = try await NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration())
      return true
    } catch {
      Log.sharing.error("\(app.lastPathComponent, privacy: .public) didn't open: \(error, privacy: .public)")
      return false
    }
  }
}
