import CoreGraphics
import Dispatch
import IOKit
import IOKit.ps
import Synchronization

/// Tells whether this Mac's lid is closed with nothing keeping it awake (``LidState``): at once, then on every change,
/// from the power manager's notices, which come as the lid opens or closes and as what keeps a closed Mac awake
/// changes. No timer: a change between notices is read at the next one, or at the next ``check()``.
// Safe: its one C pointer, the notice port, is made, used and torn down on its own queue alone.
@safe
final class LidWatch: Sendable {
  // Unsafe: the port is a C pointer, used only on `queue`.
  @unsafe private struct Notices {
    let port: IONotificationPortRef
    let notifier: io_object_t
  }

  private let changed: @Sendable (Bool) -> Void
  private let read: @Sendable () -> LidState
  private let last = Mutex<Bool?>(nil)
  private let queue = DispatchQueue(label: "dev.theiskaa.echo.lid")
  // Unsafe: the port and its notifier are made and torn down on `queue`, which also runs every callback.
  private nonisolated(unsafe) var notices: Notices?

  /// Starts watching; `changed` is called with the current state first, then with each change.
  ///
  /// - Parameters:
  ///   - read: Reads the lid now.
  ///   - changed: Called with whether the lid is closed with nothing keeping the Mac awake, on no particular thread.
  init(
    reading read: @escaping @Sendable () -> LidState = { LidWatch.now },
    _ changed: @escaping @Sendable (Bool) -> Void
  ) {
    self.changed = changed
    self.read = read
    queue.sync {
      unsafe notices = listen()
    }
    check()
  }

  /// Reads the lid again, and reports it if it changed: read, compared and told under one lock, as the power
  /// manager's notices and the screen locking both ask, so a reading taken first is never told after a later one.
  func check() {
    last.withLock { last in
      let closed = read().closed
      guard last != closed else {
        return
      }
      last = closed
      changed(closed)
    }
  }

  /// Stops watching: no change is reported after it returns.
  func stop() {
    queue.sync {
      guard let notices = unsafe notices else {
        return
      }
      unsafe self.notices = nil
      unsafe IOObjectRelease(notices.notifier)
      unsafe IONotificationPortDestroy(notices.port)
      // Unsafe: balances the retain `listen` passed as the callback's context, now that no callback can come.
      unsafe Unmanaged.passUnretained(self)
        .release()
    }
  }

  // The power manager's general notices, among them the lid's, delivered on `queue`; nil when they can't be had, as
  // the lid is then read only at each check.
  private func listen() -> Notices? {
    let root = unsafe IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    defer { IOObjectRelease(root) }
    guard root != 0, let port = unsafe IONotificationPortCreate(kIOMainPortDefault) else {
      Log.sharing.error("The lid can't be watched")
      return nil
    }
    unsafe IONotificationPortSetDispatchQueue(port, queue)
    // Unsafe: retained for the callback, released in `stop` once the notifier that calls back is gone.
    let context = unsafe Unmanaged.passRetained(self)
      .toOpaque()
    var notifier = io_object_t(0)
    let added = unsafe IOServiceAddInterestNotification(
      port,
      root,
      kIOGeneralInterest,
      Self.callback,
      context,
      &notifier
    )
    guard added == kIOReturnSuccess else {
      unsafe Unmanaged<LidWatch>.fromOpaque(context)
        .release()
      unsafe IONotificationPortDestroy(port)
      Log.sharing.error("The lid can't be watched: \(added, privacy: .public)")
      return nil
    }
    return unsafe Notices(port: port, notifier: notifier)
  }

  // Unsafe: the context is the watch `listen` retained, alive until `stop` releases it after the last callback.
  private static let callback: IOServiceInterestCallback = { context, _, _, _ in
    guard let context = unsafe context else {
      return
    }
    unsafe Unmanaged<LidWatch>.fromOpaque(context)
      .takeUnretainedValue()
      .check()
  }

  /// The lid now, with what would keep the Mac awake closed; open when it can't be read, so nothing is held back then.
  /// Sleep turned off is the power manager's own `SleepDisabled`, which `pmset disablesleep` sets.
  static var now: LidState {
    let root = unsafe IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    defer { IOObjectRelease(root) }
    let clamshell = unsafe IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, nil, 0)?
      .takeRetainedValue()
    let sleepOff = unsafe IORegistryEntryCreateCFProperty(root, "SleepDisabled" as CFString, nil, 0)?
      .takeRetainedValue()
    return LidState(
      lidClosed: clamshell as? Bool ?? false,
      otherDisplay: onlineDisplays.contains { CGDisplayIsBuiltin($0) == 0 },
      onPower: powerSource == kIOPMACPowerKey,
      sleepOff: sleepOff as? Bool ?? false
    )
  }

  private static var onlineDisplays: [CGDirectDisplayID] {
    var count = UInt32(0)
    guard unsafe CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else {
      return []
    }
    var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
    guard unsafe CGGetOnlineDisplayList(count, &displays, &count) == .success else {
      return []
    }
    return Array(displays.prefix(Int(count)))
  }

  private static var powerSource: String? {
    let info = unsafe IOPSCopyPowerSourcesInfo()?
      .takeRetainedValue()
    return unsafe IOPSGetProvidingPowerSourceType(info)?
      .takeUnretainedValue() as String?
  }
}
