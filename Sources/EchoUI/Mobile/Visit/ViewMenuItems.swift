import SwiftUI

/// What the window adds to the bar's View menu after a visit's controls (``WindowItemsState``), as the menu's items:
/// the Mac's sound; with the stats before them, what shows over the picture, the keys row's two and the keyboard's;
/// then, apart, the way to point while controlling, unless the way to point has a button of its own beside the menu,
/// and a menu named for the Mac with its own, under why they are greyed out while they are.
struct ViewMenuItems: View {
  let state: WindowItemsState
  /// Whether the way to point stands among them.
  var pointing = true
  /// The Mac's sound, heard or muted from here as from its mark after the Mac's name; nil for none.
  var sound: SoundButtonState?
  let send: (MobileEvent) -> Void

  var body: some View {
    if let sound {
      Button(sound.label, systemImage: sound.symbol) { send(.main(.viewer(.wantSound(sound.pressHears)))) }
    }
    Button(state.keys, systemImage: KeyRowSymbols.keysRow) { send(.toggleKeys) }
    Button(state.customize, systemImage: KeyRowSymbols.customize) { send(.customizeKeys) }
    if let keyboard = state.keyboard {
      Button(keyboard, systemImage: state.keyboardSymbol) {
        send(.toggleKeyboard)
      }
    }
    Divider()
    if pointing, let pointing = state.pointing {
      Button(pointing.title, systemImage: pointing.symbol) { send(.switchPointing) }
    }
    if let mac = state.mac {
      Menu {
        MacCommandItems(mac, send: send)
      } label: {
        Label(mac.name, systemImage: mac.symbol)
      }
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
