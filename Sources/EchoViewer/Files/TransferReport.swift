import EchoLink
import EchoWire

/// Where the transfer under way has got to, for the window.
public struct TransferReport: Equatable, Sendable {
  /// A transfer's stage.
  public enum Stage: Equatable, Sendable {
    /// Looking at what was dropped, before anything is sent.
    case reading
    /// Sending: the bytes of files handed to the link, of all of them, never fewer than shown before.
    case sending(sent: UInt64, of: UInt64)
    /// The link dropped under it: it waits for the connection, where it stood, to go on once it is back.
    case paused(sent: UInt64, of: UInt64)
    /// Over.
    case ended(FileEnd)
  }

  /// The first item's name, as it goes.
  public var name: String
  /// How many items were dropped together, a folder counting as one.
  public var count: Int
  /// Where it has got to.
  public var stage: Stage
  /// The bytes of every file, once they were looked at.
  public var bytes: UInt64 = 0
  /// How many drops wait their turn behind it.
  public var waiting: Int
  /// Links left out of the folders sent, as what they point at didn't go.
  public var linksLeftOut: Int
  /// Items dropped with the files that never reached this Mac, so weren't sent.
  public var missed: Int
  /// Why the files go: dropped, or pasted.
  public var purpose: FilePurpose
  /// For a paste, the number of the ⌘V it was sent for; nil for a drop.
  public var paste: Int?
  /// Whether the person asked for it to be kept in the other Mac's Downloads, in Echo; it went so only when its
  /// purpose says it was kept.
  public var keepAsked = false
  /// Whether it ended so that it may go again, and its files are held for that (``Transfers/takeFailed()``).
  public var sendsAgain = false
  /// Where it comes among the reports of a visit's transfers, which only grows as they are made, so one made before
  /// a report shown already, though told after it, is known to be stale; 0 for one made outside them.
  public internal(set) var order = 0

  /// Creates a report.
  public init(
    name: String,
    count: Int,
    stage: Stage,
    waiting: Int = 0,
    linksLeftOut: Int = 0,
    missed: Int = 0,
    purpose: FilePurpose = .dropped
  ) {
    self.name = name
    self.count = count
    self.stage = stage
    self.waiting = waiting
    self.linksLeftOut = linksLeftOut
    self.missed = missed
    self.purpose = purpose
  }

  /// Whether it says something past the report shown last: not when it was made before that one, though told after it.
  /// One made outside the transfers always does.
  ///
  /// - Parameter shown: The ``order`` of the report shown last; 0 before any.
  /// - Returns: Whether it does.
  public func follows(_ shown: Int) -> Bool {
    order == 0 || order > shown
  }

  /// Whether cancelling still changes anything: once every byte is handed over, the other Mac is placing them. Files
  /// that are all empty have no byte to hand over, and stay cancellable while they are offered and sent.
  public var isCancellable: Bool {
    switch stage {
    case .reading: true
    case .sending(let sent, let total), .paused(let sent, let total): sent < total || total == 0
    case .ended: false
    }
  }
}
