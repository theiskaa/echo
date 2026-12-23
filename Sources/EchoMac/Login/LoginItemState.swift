import Observation

/// Open at Login as the switch shows it: where macOS said it was last, or where the person put it since. macOS is asked
/// as Echo opens, so the first window to show the switch finds the answer there, then as such a window opens and after
/// each change, and never holds the main thread meanwhile.
@Observable
final class LoginItemState {
  private(set) var isOn = false
  /// Whether the last change didn't take, as when Echo runs from outside Applications: only while the switch is not
  /// where the person put it.
  private(set) var failed = false
  /// Whether it is on but waits for the person's approval in System Settings.
  private(set) var waits = false
  // What the person last asked for.
  private var wanted: Bool?
  // How many changes the person made, which tells an answer asked for before the last one.
  @ObservationIgnored private var changes = 0
  /// What macOS was asked last, over once it answered.
  @ObservationIgnored private(set) var asking: Task<Void, Never>?
  @ObservationIgnored private let item: LoginItem

  /// Asks macOS once.
  ///
  /// - Parameter item: Where macOS records it.
  init(_ item: LoginItem) {
    self.item = item
    refresh()
  }

  /// Asks macOS again, as the person may have changed it in System Settings; a failure is over once it matches.
  func refresh() {
    ask()
  }

  /// Opens Login Items in System Settings, where it is approved.
  func openApproval() {
    item.openApproval()
  }

  /// Turns it on or off: the switch stays where the person put it, and what went wrong before stays said, until macOS
  /// answers.
  func set(_ on: Bool) {
    isOn = on
    wanted = on
    changes += 1
    ask(turning: on)
  }

  // Turns it on or off, if asked to, then asks where it stands.
  private func ask(turning on: Bool? = nil) {
    let before = asking
    let change = changes
    // Unstructured: neither a click nor a window opening waits for macOS. Each ask waits for the one before it, so
    // changes reach macOS in the order the person made them, and runs to its end on its own. Begun at once, as a plain
    // task's first question would wait for the launch's turn to end.
    asking = Task.immediate {
      await before?.value
      let refused = if let on { await !item.set(on) } else { failed }
      let status = await item.status()
      // Changed again meanwhile: that change's own answer is the one shown.
      guard change == changes else {
        return
      }
      isOn = status.isOn
      waits = status.waits
      failed = refused && isOn != wanted
    }
  }
}
