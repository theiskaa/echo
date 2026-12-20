import EchoModel

/// A Mac's name and icon while the person changes them: which Mac, where, and the draft, which every place the Mac
/// shows follows until it is saved or put back. Pure.
package struct MacEdit: Equatable {
  /// What the Mac's looks are kept by: this device, or a Mac by its ``ListedMac/choiceID``.
  package enum Mac: Equatable {
    /// The device the person is at.
    case thisDevice
    /// Another Mac, by its ``ListedMac/choiceID``.
    case other(id: String)
  }

  /// The Mac being changed.
  package let mac: Mac
  /// Where it is being changed.
  package let place: EditPlace
  /// The Mac's own name, which an empty field gives back.
  package let own: String
  /// The field's text.
  package private(set) var name: String
  /// The icon picked, if any.
  package private(set) var icon: MacIcon?

  /// Starts changing a Mac's look.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - place: Where it is being changed.
  ///   - own: Its own name.
  ///   - look: What is chosen for it now.
  package init(_ mac: Mac, place: EditPlace, own: String, look: MacLook) {
    self.mac = mac
    self.place = place
    self.own = own
    name = look.name ?? ""
    icon = look.icon
  }

  /// The look the draft keeps.
  package var look: MacLook {
    MacLook(name: MacName.chosen(name, own: own), icon: icon)
  }

  /// Takes in what the person typed or picked. Saving and putting back are the owner's.
  ///
  /// - Parameter event: What they did.
  package mutating func change(_ event: MacEditorEvent) {
    switch event {
    case .name(let text):
      name = MacName.typed(text)
    case .icon(let picked):
      icon = picked
    case .reset:
      (name, icon) = ("", nil)
    case .save, .cancel:
      break
    }
  }

  /// What the person did to the draft: Save ends it and gives it back to be kept, Cancel ends it, and the rest change
  /// it. Once it has ended nothing counts, as the editor closing and the field losing the keys follow Save and Cancel.
  ///
  /// - Parameters:
  ///   - event: What they did.
  ///   - editing: The draft, if one is open.
  /// - Returns: The draft to keep, on Save.
  package static func answer(_ event: MacEditorEvent, to editing: inout MacEdit?) -> MacEdit? {
    guard let open = editing else {
      return nil
    }
    switch event {
    case .save:
      editing = nil
      return open
    case .cancel:
      editing = nil
    case .name, .icon, .reset:
      editing?.change(event)
    }
    return nil
  }

  /// The looks with the draft in place, as everything shows them while it is typed.
  ///
  /// - Parameter looks: The looks kept.
  /// - Returns: The looks shown.
  package func shown(over looks: MacLooks) -> MacLooks {
    var shown = looks
    switch mac {
    case .thisDevice:
      shown.thisDevice = look
    case .other(let id):
      shown.keep(look, for: id)
    }
    return shown
  }
}
