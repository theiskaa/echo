@testable import EchoHost

extension HeldTransfers.Found {
  /// What a resume took, with the ticket its end is handed over with; nil when it took nothing.
  var taken: (held: Held, ticket: HeldTransfers.Ticket)? {
    if case .taken(let held, let ticket) = self { (held, ticket) } else { nil }
  }

  /// Whether nothing that began with the resume's offer was held.
  var isGone: Bool {
    if case .gone = self { true } else { false }
  }
}
