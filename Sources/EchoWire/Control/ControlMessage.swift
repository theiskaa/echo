/// Every message the control lane carries.
public enum ControlMessage: Sendable, Equatable {
  /// The viewer's first message.
  case hello(Hello)
  /// The shared Mac's answer to it.
  case welcome(Welcome)
  /// The viewer's commitment to its pairing value.
  case pairCommit(PairCommit)
  /// The shared Mac's pairing value.
  case pairValue(PairValue)
  /// The viewer's pairing value.
  case pairReveal(PairReveal)
  /// The person's decision about pairing.
  case pairResult(PairResult)
  /// The shared Mac's displays.
  case displays(Displays)
  /// What the viewer shows.
  case viewport(Viewport)
  /// The picture the shared Mac now sends.
  case streamStarted(StreamStarted)
  /// The viewer asks for a key frame.
  case keyFrameRequest(KeyFrameRequest)
  /// A change on the shared Mac.
  case notice(Notice)
  /// A clock reading.
  case clockProbe(ClockProbe)
  /// The answer to a clock reading.
  case clockReply(ClockReply)
  /// How far apart the viewer's clock probes come from now on.
  case beat(Beat)
  /// Text copied on the shared Mac, sent when the viewer lets go, and to an iPhone or iPad also as it is copied.
  case clipboard(ClipboardText)
  /// Files or a picture copied on the shared Mac, offered when text copied there would be sent.
  case filesOffered(FilesOffered)
  /// The files a drag there carries, offered as the pointer left the picture with its press.
  case dragOffered(DragOffered)
  /// The shared Mac's ways into the tailnet, once a session.
  case routes(Routes)
  /// The most new pictures a second the viewer asks for.
  case frameCap(FrameCap)
  /// The shape of the shared Mac's pointer, for a viewer that may control it.
  case pointerShape(PointerShape)
  /// Where the shared Mac's focus is, for a viewer that may control it.
  case focus(Focus)
  /// Whether the viewer wants to hear where the shared Mac's focus is.
  case focusWanted(FocusWanted)
  /// A system action the viewer asked for that the shared Mac couldn't carry out.
  case actionOff(ActionOff)
  /// The viewer's proof that it read the code the shared Mac shows.
  case pairInvite(PairInvite)
  /// The shared Mac's answer to a proof that matches no invite it holds good.
  case inviteSpent(InviteSpent)
  /// The viewer asks for the shared Mac's tailnet's Macs.
  case tailnetWanted(TailnetWanted)
  /// The shared Mac's tailnet's Macs, for a viewer that asked.
  case tailnetMacs(TailnetMacs)
  /// How the shared Mac repeats a held key, for a viewer that asked and may control it.
  case keyRepeatPace(KeyRepeatPace)
  /// The viewer asks how the shared Mac repeats a held key.
  case keyRepeatWanted(KeyRepeatWanted)
  /// The viewer asks to hear the shared Mac, or to stop.
  case soundWanted(SoundWanted)
  /// The shared Mac's answer to the newest ask to hear it, or the news that it stopped.
  case sound(SoundState)
  /// The viewer is ready for the sound a setup describes.
  case soundReady(SoundReady)
  /// The shared Mac keeps files sent to be kept, for a viewer that asked.
  case keepsSentFiles(KeepsSentFiles)
  /// The viewer asks whether the shared Mac keeps files sent to be kept.
  case keepsSentFilesWanted(KeepsSentFilesWanted)
  /// Nothing copied on the shared Mac went as the viewer let go.
  case nothingCopied(NothingCopied)
  /// Whether the viewer may unlock the shared Mac from its lock screen now.
  case mayUnlock(MayUnlock)
  /// Whether the shared Mac's lid is closed with nothing keeping it awake.
  case lid(Lid)
  /// The shared Mac posts typing that waited out a stall where only the viewer's own input moved its focus since.
  case typesLate(TypesLate)
  /// Another account came in front on the shared Mac, which ends the session next.
  case otherAccount(OtherAccount)
  /// The viewer asks what it can open on the shared Mac by name.
  case thingsWanted(ThingsWanted)
  /// The shared Mac's windows and apps, for a viewer that asked.
  case things(MacThings)
  /// The menu commands of the app in front on the shared Mac, after them.
  case commands(MenuCommands)
  /// A thing the viewer asked to open that the shared Mac couldn't.
  case thingNotOpened(ThingNotOpened)
  /// The viewer asks for the icon of an app the shared Mac named.
  case appIconWanted(AppIconWanted)
  /// The icon of an app the shared Mac named, for a viewer that asked.
  case appIcon(AppIcon)
  /// The viewer asks for a picture of a window the shared Mac named.
  case windowPictureWanted(WindowPictureWanted)
  /// A picture of a window the shared Mac named, for a viewer that asked.
  case windowPicture(WindowPicture)
  /// Where a window the viewer opened stands on the shared Mac now.
  case windowPlaced(WindowPlaced)
}
