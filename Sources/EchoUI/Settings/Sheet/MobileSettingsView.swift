import SwiftUI

/// Settings on iOS, in a sheet over the window, organised as iOS's own Settings is: a first page with a row for each
/// section, where it stands at the row's end, in groups; and a page for each, opened over the first in the sheet, with
/// the way back in its bar. A paired Mac's page opens from Macs, and the gestures from Touch, as Help › Gestures lists
/// them. The pages open are the state's, so Settings opens on its first page each time, and a sample can show any page.
/// It is iOS's own because it is a sheet: the Mac's Settings is a window with a sidebar and a page for each section.
/// Its device card, its sections, their icons and names, its rows, Picture's page, the shortcut's card, About and
/// Forget's question are the Mac's; the shortcut's card, Customize Keys and the form for a shortcut open from Keyboard;
/// the card's recorder is the view given, which takes the next key typed while the card waits. Esc on a keyboard closes
/// Settings from whichever page is in front, as it closes a sheet on iOS, while the state says it does; a page back is
/// the bar's own button.
struct MobileSettingsView<Recorder: View>: View {
  let state: MobileSettingsState
  let send: (SettingsSheetEvent) -> Void
  @ViewBuilder let recorder: Recorder

  var body: some View {
    NavigationStack(path: Binding(get: { state.path }, set: { send(.path($0)) })) {
      MobileSettingsHome(state: state, send: send)
        .navigationDestination(for: MobileSettingsPage.self) { page in
          destination(page)
        }
    }
    // On the sheet and not in a page's bar, so the key reaches it whichever page is in front: the first page's bar has
    // the button a person sees.
    .background {
      EscapeKey(title: state.close, isOn: state.closesOnEscape) { send(.close) }
    }
  }

  // A page opened over the first. The Mac's own sections never open here, and a Mac no longer paired has no page.
  @ViewBuilder private func destination(_ page: MobileSettingsPage) -> some View {
    switch page {
    case .section(.macs):
      MobileMacsPage(state: state.macs, title: state.title(of: .macs), send: send)
    case .section(.picture):
      SheetPage(title: state.title(of: .picture)) {
        PicturePage(state: state.picture, look: .sheet) { send(.settings(.picture($0))) }
      }
    case .section(.keyboard):
      MobileKeyboardPage(state: state.keyboard, title: state.title(of: .keyboard), send: send)
    case .section(.touch):
      MobileTouchPage(state: state.touch, title: state.title(of: .touch), send: send)
    case .section(.about):
      SheetPage(title: state.title(of: .about)) {
        AboutPage(state: state.about) { _ in }
      }
    case .section(.sharing):
      EmptyView()
    case .mac(let id):
      if let mac = state.macs.mac(id) {
        MobileMacPage(mac: mac, state: state.macs, send: send)
      }
    case .gestures:
      GestureList(state: state.gestures, look: .sheet, again: { send(.showLesson) }, close: nil)
        .sheetPageTitle(state.gestures.title)
    case .controlShortcut:
      MobileShortcutPage(state: state.keyboard.shortcut, title: state.keyboard.shortcutPage, send: send) {
        recorder
      }
    case .customizeKeys:
      KeyRowEditorPage(state: state.keyboard.editor) { send(.keyEditor($0)) }
    case .shortcut:
      if let form = state.keyboard.shortcutForm {
        ShortcutEditorPage(state: form) { send(.shortcutEditor($0)) }
      }
    }
  }
}

#if DEBUG
  #Preview("The first page") {
    MobileSettingsView(state: PreviewStates.mobileSettings) { _ in
    } recorder: {
      EmptyView()
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
  }

  #Preview("Keyboard, dark") {
    MobileSettingsView(state: PreviewStates.mobileSettings(at: [.section(.keyboard)])) { _ in
    } recorder: {
      EmptyView()
    }
    .frame(width: SettingsLayout.column, height: SettingsLayout.size.height)
    .preferredColorScheme(.dark)
  }
#endif
