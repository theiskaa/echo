/// How the card of the Mac's windows shows them.
public enum WindowCardLook: Int, Equatable, Sendable, CaseIterable {
  /// Their pictures, two to a line.
  case pictures
  /// Their pictures, one to a line.
  case largePictures
  /// Their apps' icons and their names, two to a line.
  case names
}
