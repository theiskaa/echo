import EchoModel

extension VisitShown {
  /// The visit on the card: connecting with its rings, a message, or the picture with its controls in the header, and
  /// there the way out: Cancel until the Mac lets this one in, then Disconnect; beside the header's state, the mark
  /// that says the device saves, while it does. For its first moments, before connecting shows, the Mac's page stays:
  /// nil.
  package var page: (HeaderState, StageState)? {
    let stage: StageState
    if let message = chrome.message {
      stage = message.isBusy ? .connecting(message) : .message(message)
    } else if chrome.hasPicture {
      stage = .picture
    } else {
      return nil
    }
    let header = HeaderState(
      name: chrome.name,
      status: chrome.status,
      dot: chrome.dot,
      controls: chrome.hasPicture && chrome.message == nil ? chrome : nil,
      leave: chrome.trailing,
      pulse: pulse,
      saving: chrome.saving
    )
    return (header, stage)
  }
}
