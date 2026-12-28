import Foundation

/// The sheet for adding a Mac on iOS: its title, its way out, how to scan and the camera where it can scan, every
/// other way to add a Mac, as the page for adding one has them, and, after a read or a pairing begun in it, the wait on
/// that Mac.
public struct ScanSheetState: Equatable, Sendable {
  /// "Scan the Code" while the camera shows alone, else "Add a Device".
  public var title: String
  /// "Close", what VoiceOver calls the round button that closes it.
  public var close: String
  /// Whether the camera shows: where it can scan, unless the person asked for another way to add a Mac.
  public var camera: Bool
  /// How to scan, over the camera: where the Mac shows its code, the names of what to choose there in bold.
  public var aim: AttributedString
  /// What was wrong with the last read, such as that it isn't an Echo code, for a moment in the place of how to scan;
  /// nil for nothing.
  public var note: String?
  /// "Type Its Name Instead", under the camera: the other way in, in sight at the camera's height. It keeps its room
  /// through the wait a read began, so the sheet stands as tall after the read; nil where the sheet has no camera.
  public var typeName: String?
  /// How many times the person chose to type a Mac's name since the sheet went up, or to have it go up: each time the
  /// field for it takes the keyboard.
  public var nameAsks: Int
  /// The other ways to add a Mac: the Macs found nearby, a Mac by its name or its code, with why the camera can't scan
  /// where it can't, and where to get Echo for the Mac.
  public var page: AddMacPageState
  /// The wait on the Mac just scanned or paired, its camera stopped; nil while the person adds one.
  public var wait: ScanWaitState?

  /// Whether it shows every way to add a Mac but the camera, at its full height: without the camera, until the person
  /// chooses to scan or to type a Mac's name, or a read begins the wait.
  public var showsOtherWays: Bool {
    wait == nil && !camera && nameAsks == 0
  }

  /// Whether it shows the field for a Mac's name alone, also in the camera's place.
  public var showsName: Bool {
    wait == nil && nameAsks > 0
  }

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
    self.wait = wait
  }
}
