/// Where a place on the picture lands on the other Mac: the display shown, and how many times the person chose another
/// display in the visit. Input made at one place lands only while it is still the place, so a press or a drop aimed at
/// one display never lands on another chosen since, even one chosen and chosen back.
package struct DisplayPlace: Equatable, Sendable {
  /// The display shown.
  package let display: UInt32
  /// How many times another display was chosen in the visit.
  package let switches: Int
}
