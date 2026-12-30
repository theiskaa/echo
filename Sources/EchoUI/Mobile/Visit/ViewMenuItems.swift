import SwiftUI

/// What the window adds to the bar's View menu after a visit's controls (``WindowItemsState``), as the menu's items:
/// the way to point while controlling, named with the one chosen; the keys row's two and the keyboard's, in a menu; the
/// Mac's sound; and a menu named for the Mac with its own, where the page has them nowhere else.
struct ViewMenuItems: View {
  let state: WindowItemsState
  /// The Mac's sound, heard or muted from here as from its mark in the bar; nil for none.
  var sound: SoundButtonState?
  /// The card of the Mac's windows, where its button has no room of its own; nil elsewhere.
  var windows: WindowsButtonState?
  let send: (MobileEvent) -> Void

  var body: some View {
    if let windows = windows ?? state.menuWindows {
      Button(windows.title, systemImage: KeyRowSymbols.windows) { send(.keys(.windows(.toggle))) }
        .disabled(!windows.isEnabled)
    }
    if let fullScreen = state.fullScreen {
      Button(fullScreen, systemImage: state.fullScreenSymbol) { send(.main(.toggleFullScreen)) }
    }
    if let pointing = state.pointing {
      Menu {
        Picker(
          pointing.menu,
          selection: Binding(get: { pointing.isTrackpad }, set: { point(trackpad: $0, from: pointing) })
        ) {
          Label(pointing.trackpad.title, systemImage: pointing.trackpad.symbol)
            .tag(true)
          Label(pointing.touch.title, systemImage: pointing.touch.symbol)
            .tag(false)
        }
        .pickerStyle(.inline)
        .labelsHidden()
      } label: {
        MenuValueLabel(title: pointing.menu, value: pointing.now.title, symbol: pointing.now.symbol)
      }
    }
    Menu(state.keysMenu, systemImage: KeyRowSymbols.keysRow) {
      Button(state.keys, systemImage: KeyRowSymbols.keysRow) { send(.toggleKeys) }
      Button(state.customize, systemImage: KeyRowSymbols.customize) { send(.customizeKeys) }
      if let keyboard = state.keyboard {
        Button(keyboard, systemImage: state.keyboardSymbol) {
          send(.toggleKeyboard)
        }
      }
    }
    if let sound {
      Button(sound.label, systemImage: sound.symbol) { send(.main(.viewer(.wantSound(sound.pressHears)))) }
        .disabled(!sound.isEnabled)
    }
    if let mac = state.mac {
      Menu {
        MacCommandItems(mac, send: send)
      } label: {
        Label {
          Text(mac.name)
        } icon: {
          DeviceSymbol.menuImage(mac.symbol)
        }
      }
    }
  }

  // The way chosen, told only where it isn't the one that is on, as the event switches between the two.
  private func point(trackpad: Bool, from now: PointingItemState) {
    if trackpad != now.isTrackpad {
      send(.switchPointing)
    }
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
