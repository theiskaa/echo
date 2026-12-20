import EchoFront

extension MacEdit {
  /// What keeps the draft: this Mac's look, or another Mac's by its ``ListedMac/choiceID``.
  var keeping: EchoAction {
    switch mac {
    case .thisDevice: .keepThisMacLook(look)
    case .other(let id): .keepLook(look, id: id)
    }
  }
}
