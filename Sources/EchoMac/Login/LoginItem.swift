/// Whether Echo opens when the person logs in, as macOS records it: a seam, live through `SMAppService` and faked in
/// tests. macOS answers from another process, so both asking it and telling it are waited for.
struct LoginItem {
  /// Whether it is on, and whether it then waits for the person's approval in System Settings, as after they turned
  /// Echo off in Login Items: on, but Echo doesn't open at login until then.
  var status: () async -> (isOn: Bool, waits: Bool)
  /// Turns it on or off, and returns whether macOS took the change.
  var set: (_ on: Bool) async -> Bool
  /// Opens Login Items in System Settings, where it is approved.
  var openApproval: () -> Void
}
