import Foundation

extension ControlMessage: LaneMessage {
  /// The control lane.
  public static let lane = Lane.control

  /// Reads a control message from its kind and body.
  ///
  /// - Parameters:
  ///   - kind: The kind from its header.
  ///   - body: The bytes after its header.
  /// - Returns: The message.
  /// - Throws: ``WireError`` when the kind or the body isn't a control message.
  public static func decode(kind: UInt8, body: Data) throws(WireError) -> ControlMessage {
    switch kind {
    case Hello.kind: .hello(try Framing.decode(Hello.self, from: body))
    case Welcome.kind: .welcome(try Framing.decode(Welcome.self, from: body))
    case PairCommit.kind: .pairCommit(try Framing.decode(PairCommit.self, from: body))
    case PairValue.kind: .pairValue(try Framing.decode(PairValue.self, from: body))
    case PairReveal.kind: .pairReveal(try Framing.decode(PairReveal.self, from: body))
    case PairResult.kind: .pairResult(try Framing.decode(PairResult.self, from: body))
    case Displays.kind: .displays(try Framing.decode(Displays.self, from: body))
    case Viewport.kind: .viewport(try Framing.decode(Viewport.self, from: body))
    case StreamStarted.kind: .streamStarted(try Framing.decode(StreamStarted.self, from: body))
    case KeyFrameRequest.kind: .keyFrameRequest(try Framing.decode(KeyFrameRequest.self, from: body))
    case Notice.kind: .notice(try Framing.decode(Notice.self, from: body))
    case ClockProbe.kind: .clockProbe(try Framing.decode(ClockProbe.self, from: body))
    case ClockReply.kind: .clockReply(try Framing.decode(ClockReply.self, from: body))
    case Beat.kind: .beat(try Framing.decode(Beat.self, from: body))
    case ClipboardText.kind: .clipboard(try Framing.decode(ClipboardText.self, from: body))
    case FilesOffered.kind: .filesOffered(try Framing.decode(FilesOffered.self, from: body))
    case DragOffered.kind: .dragOffered(try Framing.decode(DragOffered.self, from: body))
    case Routes.kind: .routes(try Framing.decode(Routes.self, from: body))
    case FrameCap.kind: .frameCap(try Framing.decode(FrameCap.self, from: body))
    case PointerShape.kind: .pointerShape(try Framing.decode(PointerShape.self, from: body))
    case Focus.kind: .focus(try Framing.decode(Focus.self, from: body))
    case ActionOff.kind: .actionOff(try Framing.decode(ActionOff.self, from: body))
    case FocusWanted.kind: .focusWanted(try Framing.decode(FocusWanted.self, from: body))
    case PairInvite.kind: .pairInvite(try Framing.decode(PairInvite.self, from: body))
    case InviteSpent.kind: .inviteSpent(try Framing.decode(InviteSpent.self, from: body))
    case TailnetWanted.kind: .tailnetWanted(try Framing.decode(TailnetWanted.self, from: body))
    case TailnetMacs.kind: .tailnetMacs(try Framing.decode(TailnetMacs.self, from: body))
    case KeyRepeatPace.kind: .keyRepeatPace(try Framing.decode(KeyRepeatPace.self, from: body))
    case KeyRepeatWanted.kind: .keyRepeatWanted(try Framing.decode(KeyRepeatWanted.self, from: body))
    case SoundWanted.kind: .soundWanted(try Framing.decode(SoundWanted.self, from: body))
    case SoundState.kind: .sound(try Framing.decode(SoundState.self, from: body))
    case SoundReady.kind: .soundReady(try Framing.decode(SoundReady.self, from: body))
    case KeepsSentFiles.kind: .keepsSentFiles(try Framing.decode(KeepsSentFiles.self, from: body))
    case KeepsSentFilesWanted.kind: .keepsSentFilesWanted(try Framing.decode(KeepsSentFilesWanted.self, from: body))
    case NothingCopied.kind: .nothingCopied(try Framing.decode(NothingCopied.self, from: body))
    case MayUnlock.kind: .mayUnlock(try Framing.decode(MayUnlock.self, from: body))
    case Lid.kind: .lid(try Framing.decode(Lid.self, from: body))
    case TypesLate.kind: .typesLate(try Framing.decode(TypesLate.self, from: body))
    case OtherAccount.kind: .otherAccount(try Framing.decode(OtherAccount.self, from: body))
    case ThingsWanted.kind: .thingsWanted(try Framing.decode(ThingsWanted.self, from: body))
    case MacThings.kind: .things(try Framing.decode(MacThings.self, from: body))
    case MenuCommands.kind: .commands(try Framing.decode(MenuCommands.self, from: body))
    case ThingNotOpened.kind: .thingNotOpened(try Framing.decode(ThingNotOpened.self, from: body))
    case AppIconWanted.kind: .appIconWanted(try Framing.decode(AppIconWanted.self, from: body))
    case AppIcon.kind: .appIcon(try Framing.decode(AppIcon.self, from: body))
    case WindowPictureWanted.kind:
      .windowPictureWanted(try Framing.decode(WindowPictureWanted.self, from: body))
    case WindowPicture.kind: .windowPicture(try Framing.decode(WindowPicture.self, from: body))
    case WindowPlaced.kind: .windowPlaced(try Framing.decode(WindowPlaced.self, from: body))
    default: throw .unknownKind(kind)
    }
  }

  /// The message as it goes on the control lane.
  public func encoded() -> Data {
    switch self {
    case .hello(let message): Framing.encode(message)
    case .welcome(let message): Framing.encode(message)
    case .pairCommit(let message): Framing.encode(message)
    case .pairValue(let message): Framing.encode(message)
    case .pairReveal(let message): Framing.encode(message)
    case .pairResult(let message): Framing.encode(message)
    case .displays(let message): Framing.encode(message)
    case .viewport(let message): Framing.encode(message)
    case .streamStarted(let message): Framing.encode(message)
    case .keyFrameRequest(let message): Framing.encode(message)
    case .notice(let message): Framing.encode(message)
    case .clockProbe(let message): Framing.encode(message)
    case .clockReply(let message): Framing.encode(message)
    case .beat(let message): Framing.encode(message)
    case .clipboard(let message): Framing.encode(message)
    case .filesOffered(let message): Framing.encode(message)
    case .dragOffered(let message): Framing.encode(message)
    case .routes(let message): Framing.encode(message)
    case .frameCap(let message): Framing.encode(message)
    case .pointerShape(let message): Framing.encode(message)
    case .focus(let message): Framing.encode(message)
    case .actionOff(let message): Framing.encode(message)
    case .focusWanted(let message): Framing.encode(message)
    case .pairInvite(let message): Framing.encode(message)
    case .inviteSpent(let message): Framing.encode(message)
    case .tailnetWanted(let message): Framing.encode(message)
    case .tailnetMacs(let message): Framing.encode(message)
    case .keyRepeatPace(let message): Framing.encode(message)
    case .keyRepeatWanted(let message): Framing.encode(message)
    case .soundWanted(let message): Framing.encode(message)
    case .sound(let message): Framing.encode(message)
    case .soundReady(let message): Framing.encode(message)
    case .keepsSentFiles(let message): Framing.encode(message)
    case .keepsSentFilesWanted(let message): Framing.encode(message)
    case .nothingCopied(let message): Framing.encode(message)
    case .mayUnlock(let message): Framing.encode(message)
    case .lid(let message): Framing.encode(message)
    case .typesLate(let message): Framing.encode(message)
    case .otherAccount(let message): Framing.encode(message)
    case .thingsWanted(let message): Framing.encode(message)
    case .things(let message): Framing.encode(message)
    case .commands(let message): Framing.encode(message)
    case .thingNotOpened(let message): Framing.encode(message)
    case .appIconWanted(let message): Framing.encode(message)
    case .appIcon(let message): Framing.encode(message)
    case .windowPictureWanted(let message): Framing.encode(message)
    case .windowPicture(let message): Framing.encode(message)
    case .windowPlaced(let message): Framing.encode(message)
    }
  }

  /// Which Mac may send it.
  public var sender: Sender {
    switch self {
    case .hello, .pairCommit, .pairReveal, .viewport, .keyFrameRequest, .frameCap, .beat, .focusWanted, .pairInvite,
      .tailnetWanted, .keyRepeatWanted, .soundWanted, .soundReady, .keepsSentFilesWanted,
      .thingsWanted, .appIconWanted, .windowPictureWanted:
      .viewer
    case .welcome, .pairValue, .pairResult, .displays, .streamStarted, .notice, .clipboard, .filesOffered, .dragOffered,
      .routes, .pointerShape, .focus, .actionOff, .inviteSpent, .tailnetMacs, .keyRepeatPace, .sound,
      .keepsSentFiles, .nothingCopied, .mayUnlock, .lid, .typesLate, .otherAccount,
      .things, .commands, .thingNotOpened, .appIcon, .windowPicture, .windowPlaced:
      .sharedMac
    case .clockProbe, .clockReply: .either
    }
  }
}
