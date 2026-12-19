import EchoWire
import Foundation

/// How a viewer gets in, on the control lane: hello and welcome, then, the first time two Macs meet, pairing. The
/// viewer's side is ``enter(_:calling:as:knowsMac:invite:asking:pause:confirm:)`` and the shared Mac's is
/// ``admit(_:as:paired:approval:pause:)``.
public enum Admission {
  /// How long a code stays up for the person at the shared Mac to compare and answer.
  public static let decisionWindow = Duration.seconds(60)
  // Every answer but the person's decision is immediate, so this only bounds a Mac that has gone quiet.
  static let answerLimit = Duration.seconds(5)
  // A hello or a pairing message fits in a few hundred bytes; nothing longer is read from a Mac not yet trusted.
  static let unpairedLongest = 512

  /// The name a device gave, or what it is, as "An iPad", when it gave none, or only spaces, which would show as
  /// nothing. A shared Mac is always a Mac.
  ///
  /// - Parameters:
  ///   - name: The name it gave.
  ///   - device: What kind of device it said it is.
  /// - Returns: The name to show.
  static func named(_ name: String, device: ViewerKind = .mac) -> String {
    guard
      name.trimmingCharacters(in: .whitespacesAndNewlines)
        .isEmpty
    else {
      return name
    }
    return switch device {
    case .mac: String(localized: "A Mac", comment: "The name of a Mac that gave none")
    case .iPhone: String(localized: "An iPhone", comment: "The name of an iPhone that gave none")
    case .iPad: String(localized: "An iPad", comment: "The name of an iPad that gave none")
    }
  }

  // Sends one admission message, given as long as an answer is: a send that never leaves ends the exchange.
  static func say(
    _ message: ControlMessage,
    on link: Link,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) {
    try await withDeadline(answerLimit, failure: .closed, pause: pause) { () async throws(LinkError) in
      try await link.control.send(message)
    }
  }
}
