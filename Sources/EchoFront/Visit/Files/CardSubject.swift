/// Which of a visit's transfers or fetches the files card tells of, counted as each begins.
package enum CardSubject: Equatable, Sendable {
  /// Files an app still hands over.
  case getting
  /// A transfer to the other Mac.
  case transfer(Int)
  /// An offer or a fetch from it.
  case fetch(Int)

  /// The one the card shows of what the files show now: the same one the presenter draws.
  ///
  /// - Parameter files: What the files show.
  /// - Returns: The one; nil when the card shows nothing of them.
  static func of(_ files: FilesShown) -> CardSubject? {
    if files.getting != nil {
      return .getting
    }
    if ViewerPresenter.showsFetch(files) {
      return .fetch(files.fetchNumber)
    }
    return files.transfer.map { _ in .transfer(files.transferNumber) }
  }
}
