import EchoWire

/// What comes from the other Mac by itself after a let go, up to ``BringRule/most``, as the device it comes to has room
/// for it: a Mac takes files or a picture, as either goes on its clipboard and is pasted; an iPhone or iPad takes a
/// picture alone, onto its clipboard, one picture file as a picture (``PictureFile``), and asks before other files,
/// which are saved in its folder for the Mac they came from. While it holds the other Mac it takes nothing by itself
/// (``BringRule``).
public enum BringAlone: Equatable, Sendable {
  /// Files or a picture.
  case anything
  /// A picture alone: files wait for Bring.
  case picture

  /// Whether what is copied on the other Mac is offered as it is made while this device holds that Mac, rather than
  /// only after a let go: on an iPhone or iPad, whose person leaves Echo for another app without giving control back.
  /// Text comes then; files and a picture wait for Bring.
  public var asMade: Bool {
    self == .picture
  }

  /// Whether files brought here go on this device's clipboard, to be pasted, as on a Mac; else they are saved in a
  /// folder of this device's for the Mac they came from, where the person opens them, as on an iPhone or iPad.
  var putsFilesOnClipboard: Bool {
    self == .anything
  }

  /// Whether what the other Mac offers may come by itself.
  ///
  /// - Parameter offered: The offer.
  /// - Returns: Whether it may.
  func takes(_ offered: FilesOffered) -> Bool {
    switch self {
    case .anything: true
    case .picture: offered.purpose == .pastedPicture || takesAsPicture(offered)
    }
  }

  /// Whether a copy of files comes here as the picture it holds, onto the clipboard, rather than as a file: one picture
  /// file, on a device that keeps files in a folder of its own.
  ///
  /// - Parameter offered: The offer.
  /// - Returns: Whether it does.
  func takesAsPicture(_ offered: FilesOffered) -> Bool {
    !putsFilesOnClipboard && PictureFile.isOne(offered)
  }
}
