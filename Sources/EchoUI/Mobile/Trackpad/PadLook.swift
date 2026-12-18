/// How the trackpad under the picture is made, while one look is chosen from several: today's flat surface, a raised
/// slab, a Liquid Glass pane or a well sunk into the page. Only a debug launch picks one; every other build draws
/// today's.
public enum PadLook: String, CaseIterable, Equatable, Sendable {
  /// Today's: one flat surface a half step lighter than the page, finely grained, with a hairline round it.
  case flat
  /// A machined slab standing off the page, as a Magic Trackpad: a lit top face, a visible side and a shadow.
  case slab
  /// A pane of the system's Liquid Glass resting in a tray, lit at its rim.
  case glass
  /// A well sunk into the page, as a MacBook's trackpad: shaded inside its top edge and lit along its lower lip.
  case well
}
