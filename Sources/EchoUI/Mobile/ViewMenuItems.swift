import SwiftUI

/// What the window adds to the bar's View menu after a visit's controls (``WindowItemsState``), as the menu's items:
/// the keys row's two, the keyboard's, the way to point while controlling, unless the way to point has a button of its
/// own beside the menu, and a menu named for the Mac with its own, under why they are greyed out while they are.
struct ViewMenuItems: View {
  let state: WindowItemsState
  /// Whether the way to point stands among them.
  var pointing = true
  let send: (MobileEvent) -> Void

  var body: some View {
    Button(state.keys, systemImage: KeyRowSymbols.keyboard) { send(.toggleKeys) }
    Button(state.customize, systemImage: KeyRowSymbols.customize) { send(.customizeKeys) }
    if let keyboard = state.keyboard {
      Button(keyboard, systemImage: state.keyboardSymbol) {
        send(.toggleKeyboard)
      }
    }
    if pointing, let pointing = state.pointing {
      Button(pointing.title, systemImage: pointing.symbol) { send(.switchPointing) }
    }
    if let mac = state.mac {
      Menu {
        if let reason = mac.reason {
          Section(reason) {
            macItems(mac)
          }
        } else {
          macItems(mac)
        }
      } label: {
        Label(mac.name, systemImage: mac.symbol)
      }
    }
  }

  // The Mac's items, greyed out while they don't apply.
  private func macItems(_ mac: MacItemsState) -> some View {
    Group {
      Button(mac.switchApps) { send(.switchApps) }
      Button(mac.spotlight) { send(.spotlight) }
      ForEach(mac.commands, id: \.command) { item in
        Button(item.title) { send(.macCommand(item.command)) }
      }
    }
    .disabled(!mac.sends)
  }
}

#if DEBUG
  #Preview("In a View menu, as an iPad's window has them and an iPhone's") {
    HStack(spacing: Spacing.l) {
      ForEach([SampleDevice.iPad, .iPhone], id: \.name) { device in
        let items = device.samples { PreviewStates.mobileViewMenu.windowItems }
        if let items {
          Menu(device.name) {
            ViewMenuItems(state: items) { _ in }
          }
        }
      }
    }
    .padding()
  }
#endif
