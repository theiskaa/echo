import SwiftUI

/// The items of the menu named for the visited Mac, as each SwiftUI menu holds them, the bar's View menu and the menu
/// bar alike: Switch Apps, Spotlight and the Mac's commands, in order, greyed out under why they don't apply while
/// they don't; Switch Apps and Spotlight also while their own key is held down on the Mac. Those two take the keys
/// given, where the menu gives any.
public struct MacCommandItems: View {
  let items: MacItemsState
  /// The key Switch Apps takes, if any.
  var switchAppsKey: KeyboardShortcut?
  /// The key Spotlight takes, if any.
  var spotlightKey: KeyboardShortcut?
  let send: (MobileEvent) -> Void

  /// Creates the items.
  ///
  /// - Parameters:
  ///   - items: The Mac's items as they stand.
  ///   - switchAppsKey: The key Switch Apps takes, if any.
  ///   - spotlightKey: The key Spotlight takes, if any.
  ///   - send: Receives what each item sends.
  public init(
    _ items: MacItemsState,
    switchAppsKey: KeyboardShortcut? = nil,
    spotlightKey: KeyboardShortcut? = nil,
    send: @escaping (MobileEvent) -> Void
  ) {
    self.items = items
    self.switchAppsKey = switchAppsKey
    self.spotlightKey = spotlightKey
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    if let reason = items.reason {
      Section(reason) {
        commands
      }
    } else {
      commands
    }
  }

  // The items, each greyed out while it doesn't apply.
  private var commands: some View {
    Group {
      Button(items.switchApps) { send(.switchApps) }
        .keyboardShortcut(switchAppsKey)
        .disabled(!items.switchAppsSends)
      Button(items.spotlight) { send(.spotlight) }
        .keyboardShortcut(spotlightKey)
        .disabled(!items.spotlightSends)
      ForEach(items.commands, id: \.command) { item in
        Button(item.title) { send(.macCommand(item.command)) }
      }
      .disabled(!items.sends)
    }
  }
}

#if DEBUG
  #Preview("Enabled, disabled under why, and with Tab held, light and dark") {
    LightAndDark(alignment: .top, spacing: Spacing.xl) {
      HStack(alignment: .top, spacing: Spacing.xl) {
        ForEach(PreviewStates.macCommandItems, id: \.name) { sample in
          VStack(alignment: .leading, spacing: Spacing.s) {
            MacCommandItems(sample.state) { _ in }
          }
        }
      }
      .padding()
      .background(Palette.page)
    }
  }

  #Preview("Remapped: Switch Apps and Spotlight take ⌥Tab and ⌥Space") {
    Menu("Studio") {
      MacCommandItems(
        PreviewStates.macItems(sends: true),
        switchAppsKey: KeyboardShortcut(.tab, modifiers: .option),
        spotlightKey: KeyboardShortcut(.space, modifiers: .option)
      ) { _ in }
    }
    .padding()
  }
#endif
