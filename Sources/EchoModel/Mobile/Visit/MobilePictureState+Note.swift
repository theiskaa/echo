extension MobilePictureState {
  /// What the pad under the picture says, one note at a time: a tip about the keys, but one that only advises gives way
  /// to what just happened, so no news goes by unseen; then the control note, which shows only briefly; then the
  /// visit's own, of which a warm or hot device's lasts and is no news. While files are dragged over the picture their
  /// note stays there, where they drop.
  ///
  /// - Parameter tip: The tip about the keys, while there is one.
  /// - Returns: The note; nil for none.
  public func noteCard(tip: KeyRowTip?) -> NoteCardState? {
    let own = chrome.dropping ? nil : chrome.note
    let said = showsControlNote ? chrome.controlNote.lead : own
    let isNews = said != nil && (showsControlNote || !chrome.noteSaysHeat)
    if let tip, !(tip.isAdvice && isNews) {
      return tip.note
    }
    return said.map { NoteCardState(words: $0) }
  }
}
