/// What a thing the viewer opens on the shared Mac by name is.
public enum ThingKind: UInt8, Sendable, CaseIterable {
  /// A window, by its id there, which comes to the front.
  case window = 1
  /// An app, by its place in ``MacThings/apps``, which opens or comes to the front.
  case app = 2
  /// A menu command of the app that was in front, by its place in ``MenuCommands/list``, which is carried out.
  case command = 3
}
