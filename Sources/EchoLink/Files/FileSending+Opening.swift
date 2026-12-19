import EchoWire

extension FileSending {
  /// How a send opens: with its offer, from the start, or taken up on a stream that resumes it, where `resume` was
  /// sent first by the viewer.
  public enum Opening: Sendable, Equatable {
    /// A fresh offer: this end sends it, then waits for the receiver to take it.
    case offer(FileOffer)
    /// A transfer the link cut: the receiver says where it stands.
    case resume(FileResume)

    /// What the receiver's first answer comes to: the transfer goes on, from its start or where the receiver stands,
    /// or ends; a failure this end tells the receiver of first.
    enum Answered: Sendable, Equatable {
      /// The transfer goes on, from where the receiver stands when it is taken up.
      case goes(FileMaking.Start?)
      /// The transfer ended.
      case ends(FileEnd)
      /// The transfer fails, and the receiver is told.
      case fails(FileFailure)
    }

    /// How long the receiver may say nothing before it answers: the quiet limit, and for a resume as long as the
    /// receiver waits for a transfer of it still under way to be handed over, as a drop still being placed, then the
    /// time it takes to read back what it holds.
    var limit: Duration {
      switch self {
      case .offer: quietLimit
      case .resume(let resume): ComeBack.tries + quietLimit(for: resume.offer.bytes)
      }
    }

    /// What the receiver's first answer comes to.
    ///
    /// - Parameters:
    ///   - heard: The answer, the person's cancel, or the quiet limit passing.
    ///   - walk: The entries, which a resume's place must be in.
    /// - Returns: What it comes to.
    func answered(_ heard: Heard, in walk: FileWalk) -> Answered {
      switch (self, heard) {
      case (_, .cancelled):
        return .ends(.failed(.cancelled))
      case (_, .reply(.ended)), (_, .reply(.unreadable)), (_, .quiet):
        return .ends(Reply.gone(taken: false))
      case (_, .reply(.message(.failed(let failure)))):
        return .ends(.failed(failure))
      case (.offer, .reply(.message(.accept))):
        return .goes(nil)
      // No longer offered answers only a fetch.
      case (.offer, .reply(.message(.refuse(let refusal)))) where refusal != .gone:
        return .ends(.refused(refusal))
      case (.resume(let resume), .reply(.message(.held(let held)))):
        guard walk.items.count == resume.offer.items, let start = FileMaking.Start(held, in: walk) else {
          return .fails(.badEntry)
        }
        return .goes(start)
      case (.resume(let resume), .reply(.message(.landed(let landing)))) where resume.sharedMacReceives:
        return .ends(.landed(landing))
      case (.resume(let resume), .reply(.message(.refuse(let refusal))))
      where resume.sharedMacReceives && resume.allows(refusal):
        return .ends(.refused(refusal))
      case (_, .reply(.message)):
        return .fails(.badEntry)
      }
    }
  }
}
