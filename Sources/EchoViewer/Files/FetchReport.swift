import EchoLink
import EchoWire
import Foundation

/// Where the files the other Mac offered, copied or dragged out of the picture, have got to, for the window: waiting
/// for Bring, coming, or how they came.
public struct FetchReport: Equatable, Sendable {
  /// A fetch's stage.
  public enum Stage: Equatable, Sendable {
    /// Over what comes by itself, waiting for the person to ask.
    case asking
    /// A picture larger than one is held: never fetched.
    case tooBig
    /// Coming: the bytes of files taken so far, of all of them, never fewer than shown before.
    case getting(taken: UInt64, of: UInt64)
    /// The link dropped under it: it waits for the connection, where it stood, to go on once it is back.
    case paused(taken: UInt64, of: UInt64)
    /// A picture came whole, but something was copied here meanwhile, so it was left off the clipboard, as a picture
    /// has nowhere else to go.
    case leftOffClipboard
    /// A picture came whole while this device's clipboard couldn't be written, as with Echo in the background or the
    /// device locked: nothing was written, and the other Mac offers it again at the next let go.
    case clipboardAway
    /// Dragged out of the picture, and put where the drop asked, all of it or some.
    case placed(DragPlacement)
    /// Files came whole to a device that keeps them in a folder for them rather than on its clipboard, and stay there
    /// until the person deletes them: each item saved whose place can be told, where it is now, which Share… hands
    /// over; how many were saved, more than those when where some went can't be told for sure, as into a folder renamed
    /// meanwhile; and of how many came.
    case saved([URL], saved: Int, of: Int)
    /// Over.
    case ended(FileEnd)

    /// Whether it was dragged out of the picture and put where the drop asked.
    public var isPlaced: Bool {
      if case .placed = self {
        return true
      }
      return false
    }

    /// The stage for the log: a fixed word for each, never a name or a folder, as those say what was copied.
    var logged: String {
      switch self {
      case .asking: "asking"
      case .tooBig: "too big"
      case .getting: "getting"
      case .paused: "paused"
      case .leftOffClipboard: "left off the clipboard"
      case .clipboardAway: "clipboard away"
      case .placed: "placed"
      case .saved: "saved"
      case .ended(.landed(let landing)): "landed, \(landing.outcome)"
      case .ended(.refused(let refusal)): "refused, \(refusal)"
      case .ended(.failed(let failure)): "failed, \(failure)"
      case .ended(.cut): "cut"
      case .ended(.unanswered): "unanswered"
      case .ended(.dropped): "dropped"
      case .ended(.notOpened): "not opened"
      case .ended(.displayChanged): "display changed"
      case .ended(.notKept): "not kept"
      case .ended(.notControlled): "not controlled"
      }
    }
  }

  /// The first item's name, as the other Mac offered it.
  public var name: String
  /// Every item offered, at every depth.
  public var items: UInt32
  /// The bytes of every file offered.
  public var bytes: UInt64
  /// Copied files, a copied picture, or files dragged out of the picture.
  public var purpose: FilePurpose
  /// Where it has got to.
  public var stage: Stage
  /// While it waits for Bring, the number it waits under, which Bring from its card names, so it never brings an
  /// offer that took its place since.
  public var ask: Int?

  /// The report of an offer, at a stage.
  ///
  /// - Parameters:
  ///   - offered: The offer.
  ///   - stage: Where it has got to.
  ///   - ask: While it waits for Bring, the number it waits under.
  public init(_ offered: FilesOffered, stage: Stage, ask: Int? = nil) {
    name = offered.name
    items = offered.items
    bytes = offered.bytes
    purpose = offered.purpose
    self.stage = stage
    self.ask = ask
  }

  /// The report of a drag out of the picture, at a stage: its items are those at the top, which the card names, and
  /// its bytes are known once its transfer counts them.
  ///
  /// - Parameters:
  ///   - drag: The drag.
  ///   - counted: The offer its transfer began with, once it has.
  ///   - stage: Where it has got to.
  public init(_ drag: DragOffered, counted: FileOffer?, stage: Stage) {
    name = drag.items.first?.name ?? ""
    items = UInt32(drag.items.count)
    bytes = counted?.bytes ?? 0
    purpose = .dragged
    self.stage = stage
  }

  /// Whether nothing more becomes of it.
  public var isOver: Bool {
    switch stage {
    case .asking, .getting, .paused: false
    case .tooBig, .leftOffClipboard, .clipboardAway, .placed, .saved, .ended: true
    }
  }

  /// Whether it is coming, or waits to, and so may be cancelled.
  public var isCancellable: Bool {
    switch stage {
    case .getting, .paused: true
    case .asking, .tooBig, .leftOffClipboard, .clipboardAway, .placed, .saved, .ended: false
    }
  }
}
