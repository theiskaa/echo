import Foundation

extension InputMessage: LaneMessage {
  /// The input lane.
  public static let lane = Lane.input

  /// Reads an input message from its kind and body.
  ///
  /// - Parameters:
  ///   - kind: The kind from its header.
  ///   - body: The bytes after its header.
  /// - Returns: The message.
  /// - Throws: ``WireError`` when the kind or the body isn't an input message.
  public static func decode(kind: UInt8, body: Data) throws(WireError) -> InputMessage {
    switch kind {
    case FrameAck.kind: .frameAck(try Framing.decode(FrameAck.self, from: body))
    case Key.kind: .key(try Framing.decode(Key.self, from: body))
    case Pointer.kind: .pointer(try Framing.decode(Pointer.self, from: body))
    case Click.kind: .click(try Framing.decode(Click.self, from: body))
    case Scroll.kind: .scroll(try Framing.decode(Scroll.self, from: body))
    case LetGo.kind: .letGo(try Framing.decode(LetGo.self, from: body))
    case DraggedOut.kind: .draggedOut(try Framing.decode(DraggedOut.self, from: body))
    case ClipboardText.kind: .clipboard(try Framing.decode(ClipboardText.self, from: body))
    case PastedText.kind: .paste(try Framing.decode(PastedText.self, from: body))
    case TypedText.kind: .text(try Framing.decode(TypedText.self, from: body))
    case SystemActionRequest.kind: .systemAction(try Framing.decode(SystemActionRequest.self, from: body))
    case UnlockText.kind: .unlock(try Framing.decode(UnlockText.self, from: body))
    case OpenThing.kind: .open(try Framing.decode(OpenThing.self, from: body))
    default: throw .unknownKind(kind)
    }
  }

  /// The message as it goes on the input lane.
  public func encoded() -> Data {
    switch self {
    case .frameAck(let message): Framing.encode(message)
    case .key(let message): Framing.encode(message)
    case .pointer(let message): Framing.encode(message)
    case .click(let message): Framing.encode(message)
    case .scroll(let message): Framing.encode(message)
    case .letGo(let message): Framing.encode(message)
    case .draggedOut(let message): Framing.encode(message)
    case .clipboard(let message): Framing.encode(message)
    case .paste(let message): Framing.encode(message)
    case .text(let message): Framing.encode(message)
    case .systemAction(let message): Framing.encode(message)
    case .unlock(let message): Framing.encode(message)
    case .open(let message): Framing.encode(message)
    }
  }
}
