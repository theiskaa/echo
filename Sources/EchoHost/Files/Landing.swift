import CoreGraphics
import EchoLink
import Foundation

/// Where files the viewer drops arrive on this Mac, and what is done with them: a seam, live through `FileManager`,
/// the window server and Finder, and faked in tests.
struct Landing: Sendable {
  /// Where files arrive, one folder per session, and are kept once whole, so an app that took them can still read them
  /// after the session.
  var folder: ArrivalFolder
  /// What is under a point on this Mac's screen, in global points from the top left.
  var spot: @Sendable (CGPoint) -> DropSpot
  /// Moves items into a folder, each under a free name, never replacing anything, up to the first that can't be moved:
  /// those saved there, and those left where they were.
  var save: @Sendable (_ items: [URL], _ folder: URL) -> KeptItems
  /// Moves items sent to be kept into the folder they go to, made first when it isn't there, each under a free name,
  /// never replacing anything: those saved there, and those left where they were.
  var saveSent: @Sendable (_ items: [URL]) -> KeptItems
  /// Moves the folder of a drop the link cut out of the session's folder, so it outlasts the session: the store that
  /// writes there now and where it is, or nil when it couldn't be moved.
  var hold: @Sendable (URL) -> (store: FileStore, folder: URL)?
  /// Moves a held drop's folder into the session's folder, to go on there as one of its own: the store that writes
  /// there now and where it is, or nil when it couldn't be moved.
  var adopt: @Sendable (URL) -> (store: FileStore, folder: URL)?
}
