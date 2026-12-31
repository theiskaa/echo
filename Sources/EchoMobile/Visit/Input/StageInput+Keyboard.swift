import EchoFront
import EchoWire

/// The on-screen keyboard, which comes and goes through here alone (``OnScreenKeyboard``): as the person asks, as the
/// Mac's focus moves (``FieldKeyboard``), for words said to be fixed, and as a hardware keyboard, the card of the Mac's
/// windows, a talk or something over the picture takes its place.
extension StageInput {
  /// Whether the on-screen keyboard is up. Asked for while the person talks to type, it waits until they are done.
  var typing: Bool {
    get {
      keyboard.stand == .up
    }
    set {
      changeKeyboard { keyboard in
        if newValue {
          keyboard.comes(talking: talk != nil)
        } else {
          keyboard.goes()
        }
      }
    }
  }

  /// Whether the on-screen keyboard is up, or comes back by itself.
  var keyboardAsked: Bool {
    keyboard.stand != .away
  }

  /// Whether the on-screen keyboard follows the Mac's text fields: while controlling and taking the keys, with no
  /// hardware keyboard attached, and not while the person talks to type, whose three keys it would push away.
  var followsFields: Bool {
    controlling && takesKeys && !hardwareKeyboard && talk == nil
  }

  /// The keys row's Keyboard key: the on-screen keyboard comes while controlling, or while paused with control to come
  /// back, or goes; one that would have come back by itself stays away.
  func toggleKeyboard() {
    personBrings(!keyboardAsked && (controlling || controlReturns))
  }

  /// The on-screen keyboard went by its own key, or as its text input stopped taking the keys: the person's own hide
  /// only while it was still up.
  func keyboardHidden() {
    if typing {
      personBrings(false)
    }
  }

  /// The person brings the on-screen keyboard or puts it away, so one waiting to come to a field on the Mac doesn't.
  ///
  /// - Parameter up: Whether it comes.
  func personBrings(_ up: Bool) {
    fieldKeyboard.personChose()
    typing = up
  }

  /// The on-screen keyboard comes for the person to fix what they said, and goes with that unless it was up before.
  func bringKeyboardToFix() {
    changeKeyboard { $0.comesToFix() }
  }

  /// What was said to be fixed was sent or thrown away: a keyboard that came only for it goes, unless a line that
  /// waited its turn is back.
  func returnKeyboard() {
    if keyboard.isLent, words.isEmpty {
      typing = false
    }
  }

  /// The on-screen keyboard goes for good as control does, and for a moment while the person talks to type, looks
  /// elsewhere or has something over the picture. It comes back only to a live picture, as a password typed before one
  /// is dropped. A visit carried on after a pause has no chrome until it is drawn, so nothing says yet whether control
  /// went.
  ///
  /// - Parameters:
  ///   - focus: How the window stands.
  ///   - taking: Whether a view on the stage takes the keys.
  func keyboardFollows(_ focus: WindowFocus, taking: Bool) {
    changeKeyboard { keyboard in
      if let chrome, InputRoute.stopsForGood(focus, chrome) {
        keyboard.goes()
      } else {
        keyboard.follows(stands: taking && talk == nil, live: controlling && talk == nil)
      }
    }
  }

  /// The on-screen keyboard came, or went, which lets everything held come up.
  ///
  /// - Parameter before: How it stood.
  func keyboardChanged(from before: OnScreenKeyboard) {
    guard keyboard.stand != before.stand else {
      return
    }
    if before.stand == .up {
      keyboardWent()
    } else if typing, words.isEmpty {
      line = events.lineKept()
    }
    showTyped()
    for follower in followers.values {
      follower.keysChanged()
    }
  }

  /// A keyboard of this app is going. Only while this stage types with its own on-screen keyboard, still up as far as
  /// the stage knows, does everything held come up; once typing stopped, its going let go already, and a press since,
  /// as the hardware key that hid it, is the person's own.
  func keyboardWillHide() {
    if typing {
      keyboardWent()
    }
  }

  // While controlling, everything held comes up on the Mac, a held Delete first. Control stopping has let it all go
  // already, and the modifier keys a hardware keyboard holds are still followed for when control starts again.
  private func keyboardWent() {
    if controlling {
      releaseHeld()
    }
  }

  // Set only as it changes, as setting it draws the window again.
  private func changeKeyboard(_ change: (inout OnScreenKeyboard) -> Void) {
    var changed = keyboard
    change(&changed)
    if changed != keyboard {
      keyboard = changed
    }
  }
}
