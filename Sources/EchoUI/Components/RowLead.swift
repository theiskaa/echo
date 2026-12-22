/// What a group's rows lead with, which the lines between them start past.
enum RowLead {
  /// A tile of the group's look.
  case tile
  /// A symbol alone, as wide as the look's tile, on no ground of its own.
  case symbol
  /// A Mac's tile, where the look gives it one larger than its own (``FormLook/deviceSquare``).
  case device
  /// An icon in colours of its own (``FormRow``), smaller than the look's tile.
  case icon
  /// Nothing: the lines start where the rows' words do.
  case nothing
}
