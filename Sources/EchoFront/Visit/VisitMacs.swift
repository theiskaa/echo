import EchoUI

/// The two Macs a visit is between, as it names and draws them.
package struct VisitMacs: Equatable {
  /// The other Mac's name as shown here: the one the person chose, else its own.
  package var name: String
  /// The name the other Mac gives itself, which pairing shows, so the code is checked against the name both Macs show.
  package var ownName: String
  /// The other Mac's icon.
  package var icon: MacIcon
  /// This Mac's name, as the other Mac knows it.
  package var thisMac: String
  /// This Mac's icon.
  var thisMacIcon: MacIcon
  /// The device this end of the visit is.
  package var here: Here
}

extension VisitMacs {
  /// The two Macs as the person named them.
  ///
  /// - Parameters:
  ///   - own: The name the other Mac gives itself.
  ///   - id: The other Mac's ``ListedMac/choiceID``.
  ///   - thisMac: This Mac's own name.
  ///   - looks: The names and icons chosen.
  ///   - here: The device this end of the visit is.
  package init(own: String, id: String, thisMac: String, looks: MacLooks, here: Here) {
    let look = looks.look(id)
    self.init(
      name: look.shownName(own: own),
      ownName: own,
      icon: look.shownIcon(own: own),
      thisMac: looks.thisMac.shownName(own: thisMac),
      thisMacIcon: looks.thisMac.shownIcon(own: thisMac),
      here: here
    )
  }
}
