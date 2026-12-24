extension ViewerMessage {
  /// The message as a page of its own on iOS says it, and Close's title where it had one. The page has a way back
  /// beside it, so Close leaves the message for the bar and what is left goes on from here: a message whose answer
  /// was Close keeps its quiet button alone, or none. A help line that is a sentence, with no path
  /// to follow on the other Mac, joins the words over it.
  public var asPage: (message: ViewerMessage, close: String?) {
    var page = self
    let close = secondary?.event == .close ? secondary : action?.event == .close ? action : nil
    page.secondary = secondary?.event == .close ? nil : secondary
    page.action = action?.event == .close ? nil : action
    if let help, helpPath == nil {
      (page.body, page.help) = ("\(body) \(help)", nil)
    }
    return (page, close?.title)
  }
}
