import Foundation

/// The sheet for adding a Mac on iOS: its title, its way out, how to scan and the camera where it can scan, every
/// other way to add a Mac, as the page for adding one has them, and, after a read or a pairing begun in it, the wait on
/// that Mac.
public struct ScanSheetState: Equatable, Sendable {
  /// "Scan the Code" while the camera shows alone, else "Add a Mac".
  public var title: String
  /// "Close", what VoiceOver calls the round button that closes it.
  public var close: String
  /// Whether the camera shows: where it can scan.
  public var camera: Bool
  /// How to scan, over the camera: where the Mac shows its code, the names of what to choose there in bold.
  public var aim: AttributedString
  /// What was wrong with the last read, such as that it isn't an Echo code, for a moment in the place of how to scan;
  /// nil for nothing.
  public var note: String?
  /// "Type Its Name Instead", under the camera: the other way in, in sight at the camera's height. It keeps its room
  /// through the wait a read began, so the sheet stands as tall after the read; nil where the sheet has no camera.
  public var typeName: String?
  /// How many times the person chose to type a Mac's name since the sheet went up: each time the sheet stands at its
  /// full height and the field for it takes the keyboard.
  public var nameAsks: Int
  /// The other ways to add a Mac: the Macs found nearby, a Mac by its name, with why the camera can't scan where it
  /// can't, and where to get Echo for the Mac.
  public var page: AddMacPageState
  /// Whether it opens at its full height, the other ways in sight, rather than at the height of the camera.
  public var opensLarge: Bool
  /// The wait on the Mac just scanned or paired, its camera stopped; nil while the person adds one.
  public var wait: ScanWaitState?

  /// What stands over the camera: what was wrong with the last read, as it is written, or how to scan.
  public var step: AttributedString {
    note.map { AttributedString($0) } ?? aim
  }

  /// Creates the sheet.
  public init(
    title: String,
    close: String,
    camera: Bool,
    aim: AttributedString,
    note: String? = nil,
    typeName: String? = nil,
    nameAsks: Int = 0,
    page: AddMacPageState,
    opensLarge: Bool = false,
    wait: ScanWaitState? = nil
  ) {
    self.title = title
    self.close = close
    self.camera = camera
    self.aim = aim
    self.note = note
    self.typeName = typeName
    self.nameAsks = nameAsks
    self.page = page
    self.opensLarge = opensLarge
    self.wait = wait
  }
}
