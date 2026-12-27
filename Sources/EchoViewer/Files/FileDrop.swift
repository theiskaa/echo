import EchoLink
import EchoWire
import Foundation

/// Files the person dropped on the picture, and where; or files or a picture they pasted.
public struct FileDrop: Sendable {
  /// The files and folders, on this Mac.
  public var files: [URL]
  /// Where they were let go, across the shown display, as a pointer's; 0 unless dropped.
  public var x: UInt16
  /// Where they were let go, down the shown display, as a pointer's; 0 unless dropped.
  public var y: UInt16
  /// Why they go: dropped, or pasted.
  public var purpose: FilePurpose
  /// Where they are read, when not from the disk: a copied picture's bytes.
  public var source: FileSource?
  /// How many items dropped with them never reached this Mac, as an app that promised them didn't hand them over.
  public var missed: Int
  /// Called once it goes no more, however its transfer ended: to remove copies made for it, as of promised files.
  public var finished: @Sendable () -> Void
  /// For a paste, the number of the ⌘V it was sent for, which its card carries, so its end is told to that ⌘V.
  public var paste: Int?
  /// For a drop, whether the place it was let go at is still the one shown, asked just before it is offered: one that
  /// is no longer never goes.
  public var placed: @MainActor @Sendable () -> Bool = { true }
  /// Whether what it was sent for still holds, as the visit and the control a picker was opened under, asked with
  /// `placed`: one that no longer holds is never offered, and ends ``EchoLink/FileEnd/notControlled``.
  public var holds: @MainActor @Sendable () -> Bool = { true }
  /// Whether the person asked for it to be kept in the other Mac's Downloads, in Echo, rather than placed where they
  /// work: it goes so only to a Mac that keeps files sent so, and is placed as it would be otherwise.
  public var kept = false
  /// Whether it goes only to be kept, and is never placed: to a Mac that doesn't keep files sent so it doesn't go at
  /// all, and ends ``EchoLink/FileEnd/notKept``. It goes at no place, so it never waits for the display shown.
  public var placesNever = false

  /// Creates a drop.
  ///
  /// - Parameters:
  ///   - files: The files and folders.
  ///   - x: Across the shown display.
  ///   - y: Down the shown display.
  ///   - purpose: Why they go.
  ///   - source: Where they are read, when not from the disk.
  ///   - missed: How many items dropped with them never reached this Mac.
  ///   - finished: Called once it goes no more.
  public init(
    files: [URL],
    x: UInt16,
    y: UInt16,
    purpose: FilePurpose = .dropped,
    source: FileSource? = nil,
    missed: Int = 0,
    finished: @escaping @Sendable () -> Void = {}
  ) {
    self.files = files
    self.x = x
    self.y = y
    self.purpose = purpose
    self.source = source
    self.missed = missed
    self.finished = finished
  }
}
