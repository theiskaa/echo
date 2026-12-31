import EchoFront

/// The keyboard's part of Settings as it stands: the control shortcut, whether it is being recorded and what the last
/// key typed meanwhile did, whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space, when the keys row shows, whether Echo
/// plays haptics and whether the device plays any, whether the picture zooms to type, whether Live and Line show over
/// the keyboard, and whether ⌘. goes as Esc; how they talk to type; the keys row as the person arranged it, and a
/// shortcut of theirs while its form is open.
nonisolated struct MobileKeysChoice: Equatable {
  /// The choices for the keys that go to the Mac: the control shortcut, the remaps and ⌘. as Esc.
  var keyboard = KeyboardChoice()
  /// Whether another is being recorded.
  var recording = false
  /// What the last key typed while recording did.
  var typed: ShortcutTyped?
  /// When the keys row shows, as the person chose with Show Keys.
  var showKeys = ShowKeys.automatically
  /// Whether the keys row helps now, so When I touch shows it.
  var rowHelps = false
  /// Whether Echo plays haptics, where the device plays them.
  var haptics = true
  /// Whether the device plays haptics.
  var playsHaptics = false
  /// Whether the picture zooms in on where the person types as Echo's keyboard comes up, and follows it.
  var zoomsToType = true
  /// Whether Live and Line show over Echo's keyboard, as Line Typing says.
  var lineTyping = false
  /// How the person talks to type, and the languages they can choose to talk.
  var talk = TalkChoice()
  var talkLanguages: [TalkLanguage] = []
  /// The keys row as the person arranged it, and their own shortcuts.
  var keyRow = KeyRowChoice()
  /// A shortcut of the person's own as its form stands, while the form is open.
  var shortcut: ShortcutDraft?
  /// The visited Mac's name, which a shortcut's warning names; nil with no visit.
  var mac: String?
}
