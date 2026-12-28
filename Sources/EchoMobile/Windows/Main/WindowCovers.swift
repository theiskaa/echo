/// What of Echo's is up over the window now, and what that covers: its page and list, the home's card, the visit's
/// picture and the person's input to it. Something new over the window is added here, so each answer is given for it.
/// The page or list the window itself has over the picture is ``MobileNavigation``'s. Pure.
nonisolated struct WindowCovers: Equatable {
  /// Whether a page of the introduction shows, or may.
  var introduction: Bool
  /// Whether Settings is open.
  var settings: Bool
  /// Whether a Mac's name is being changed.
  var naming: Bool
  /// Whether Help › Gestures is open.
  var gestures: Bool
  /// Whether the sheet for adding a Mac is up.
  var scan: Bool
  /// Whether the system's picker a row of Actions opened is up.
  var picker: Bool
  /// Whether the card of what the device saves is open.
  var saving: Bool
  /// Whether Actions is open.
  var actions: Bool
  /// Whether Actions holds the picture's input: from its open until it is gone, leaving included.
  var actionsHold: Bool

  /// Whether one of Echo's sheets is up, which the home's card and the introduction's page rest under.
  var isUnderSheet: Bool {
    settings || gestures || scan
  }

  /// Whether something is over the window's page and its list, the sheet for adding a Mac and Actions aside.
  var coversWindow: Bool {
    introduction || settings || naming || gestures || picker || saving
  }

  /// Whether nothing is over the window's page and its list, Actions aside.
  var isClear: Bool {
    !coversWindow && !scan
  }

  /// Whether Actions, or the Mac on the page in front, may open.
  var mayOpen: Bool {
    isClear && !actions
  }

  /// Whether the picture is covered, so nothing goes to the Mac and the keys row goes: not by the card of what the
  /// device saves, under which the picture goes on showing.
  ///
  /// - Parameter actions: Whether Actions counts, as it does but for what it lists and the keys row it leaves in place.
  /// - Returns: Whether it is.
  func coversPicture(actions: Bool = true) -> Bool {
    isUnderSheet || (actions && actionsHold)
  }

  /// Whether nothing goes to the Mac: the picture covered, or the card of what the device saves over it. A picker holds
  /// the input itself.
  var coversInput: Bool {
    coversPicture() || saving
  }

  /// Whether the menu bar's items for the visit rest though the picture may show.
  var restsMenu: Bool {
    picker || saving
  }

  /// Whether adding a Mac may be asked for: not with its sheet up, nor behind a picker.
  var addsMac: Bool {
    !scan && !picker
  }
}
