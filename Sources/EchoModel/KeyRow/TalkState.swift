/// What shows while the person talks to type, as the microphone key starts: the words as they are heard, how to have
/// them typed, and the three keys that stand in the keys row's place meanwhile.
public struct TalkState: Equatable, Sendable {
  /// The words heard that stand, as sure as they get while the person talks.
  public var settled: String
  /// The words after them that may still change, with the space before them where their script has one.
  public var open: String
  /// Whether the words are of a script written from the right, whichever way the app's own go.
  public var isRightToLeft: Bool
  /// How large the words are.
  public var size: TalkSize
  /// What stands in the words' place while there are none: "Getting ready…", then "Listening…".
  public var placeholder: String
  /// How to send the words or fix one, said once there are any: "Tap ✓ to send it, or a word to fix it".
  public var hint: String
  /// The key that is lit: the one that types the words until the person chose, then the one they chose.
  public var end: TalkEnd
  /// Whether the microphone is open.
  public var hears: Bool
  /// "Send", which VoiceOver reads for the key that types the words.
  public var type: String
  /// "Send and Return", which it reads for the key that presses Return after them.
  public var typeAndReturn: String
  /// "Discard", which it reads for the key that throws them away.
  public var discard: String
  /// "Fix Words", the action VoiceOver offers on the key that types them.
  public var fix: String

  /// Creates the state.
  public init(
    settled: String = "",
    open: String = "",
    isRightToLeft: Bool = false,
    size: TalkSize = .standard,
    placeholder: String,
    hint: String,
    end: TalkEnd = .type,
    hears: Bool = true,
    type: String,
    typeAndReturn: String,
    discard: String,
    fix: String
  ) {
    self.settled = settled
    self.open = open
    self.isRightToLeft = isRightToLeft
    self.size = size
    self.placeholder = placeholder
    self.hint = hint
    self.end = end
    self.hears = hears
    self.type = type
    self.typeAndReturn = typeAndReturn
    self.discard = discard
    self.fix = fix
  }

  /// All that was heard, as it shows.
  package var said: String {
    settled + open
  }

  /// Whether any word was heard.
  public var hasWords: Bool {
    !settled.isEmpty || !open.isEmpty
  }

  /// What VoiceOver calls the key for `end`.
  ///
  /// - Parameter end: What the key does.
  /// - Returns: Its name.
  public func name(of end: TalkEnd) -> String {
    switch end {
    case .type: type
    case .typeAndReturn: typeAndReturn
    case .discard: discard
    }
  }
}
