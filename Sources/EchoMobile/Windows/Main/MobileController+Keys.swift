import EchoFront
import EchoUI

/// The keys over the picture: the presses that open something of the window's own, which the Mac never hears of, and
/// the keys as Customize Keys places them. Every other press goes to the stage.
extension MobileController {
  /// Does what the person did on the keys.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: KeyRowEvent) {
    switch event {
    case .lift(.palette), .activate(.palette):
      openPalette()
    case .lift(.windows), .activate(.windows):
      answer(WindowCardEvent.toggle)
    case .windows(let event):
      answer(event)
    case .lift(.lastWindow), .activate(.lastWindow):
      visit?.openLast()
    case .lift(.customize), .activate(.customize):
      // Add, under the favorites in the list of every key: those are the row's in full screen too.
      openCustomizeKeys(at: .row)
    case .favorite(let key, let isOn):
      // Held in the list of every key: on or off the favorites, as Customize Keys places it.
      settings.arrange(isOn ? .move(key, to: .more, before: nil) : .remove(key), at: .row)
    case .endTalk(let end):
      if end != .discard, fullScreen.isOn, let talk = stage?.talk.state, talk.hears, talk.hasWords {
        preferences.fullScreen.sentTalk()
      }
      stage?.keys(event)
    case .openSystemSettings:
      openSettings()
      stage?.keys(event)
    default:
      stage?.keys(event)
    }
  }

  /// Does what the person did in Customize Keys. The middle rests at its start once its keys changed.
  ///
  /// - Parameters:
  ///   - event: What they did.
  ///   - place: Where the keys stand.
  func answer(_ event: KeyRowEditorEvent, at place: KeysPlace) {
    switch event {
    case .newShortcut:
      settings.newShortcut(at: place)
    case .editShortcut(.shortcut(let id)):
      settings.editShortcut(id, at: place)
    default:
      settings.arrange(event, at: place)
      stage?.pane.middleRests(at: nil)
    }
  }

  /// Opens Settings at Customize Keys, for the keys the person has before them: full screen's sides, but the row while
  /// Echo's keyboard has it on it.
  func customizeKeys() {
    openCustomizeKeys(at: fullScreen.isOn && !fullScreen.typing ? .sides : .row)
  }

  private func openCustomizeKeys(at place: KeysPlace) {
    settings.open()
    settings.show(MobileSettingsSession.customizeKeys(place))
  }
}
