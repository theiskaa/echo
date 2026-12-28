import EchoModel

/// The two Macs a visit is between, as it names and draws them.
package struct VisitMacs: Equatable {
  /// The other Mac's name as shown here: the one the person chose, else its own.
  package var name: String
  /// The name the other Mac gives itself, which pairing shows, so the code is checked against the name both Macs show.
  package var ownName: String
  /// The other Mac's icon.
  package var icon: MacIcon
  /// This device's name, as the other Mac knows it.
  package var thisDevice: String
  /// This device's icon.
  var thisDeviceIcon: MacIcon
  /// The device this end of the visit is.
  package var here: Here
}

extension VisitMacs {
  /// The two Macs as the person named them.
  ///
  /// - Parameters:
  ///   - own: The name the other Mac gives itself.
  ///   - id: The other Mac's ``ListedMac/choiceID``.
  ///   - thisDevice: This device's own name.
  ///   - looks: The names and icons chosen.
  ///   - here: The device this end of the visit is.
  package init(own: String, id: String, thisDevice: String, looks: MacLooks, here: Here) {
    let look = looks.look(id)
    self.init(
      name: look.shownName(own: own),
      ownName: own,
      icon: look.shownIcon(own: own, device: .mac),
      thisDevice: looks.thisDevice.shownName(own: thisDevice),
      thisDeviceIcon: here.ownIcon ?? looks.thisDevice.shownIcon(own: thisDevice, device: .mac),
      here: here
    )
  }
}
