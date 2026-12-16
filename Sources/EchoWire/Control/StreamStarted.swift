/// The picture the shared Mac now sends: frames with this generation are this display, or this part of it, at this
/// size, started for the viewport it names.
public struct StreamStarted: WireMessage {
  static let kind: UInt8 = 9

  /// Grows with each change of display, part or size.
  public var generation: UInt32
  /// The display's ID on the shared Mac.
  public var display: UInt32
  /// The frames' width in pixels.
  public var width: UInt32
  /// The frames' height in pixels.
  public var height: UInt32
  /// The part of the display the frames show; nil for all of it.
  public var region: Region?
  /// The ask of the viewport it was started for, so the viewer can tell the answer to its newest viewport from that of
  /// one before.
  public var answers: UInt32
  /// The place of the display it captures: the shared Mac counts one more each time a start captures another display
  /// than the start before, and keeps it across a new size or part of the same one. Input aimed at another place lands
  /// nowhere.
  public var place: UInt32

  /// Creates the announcement.
  ///
  /// - Parameters:
  ///   - generation: Grows with each change.
  ///   - display: The display's ID.
  ///   - width: The frames' width in pixels.
  ///   - height: The frames' height in pixels.
  ///   - region: The part of the display shown; nil for all of it.
  ///   - answers: The ask of the viewport it was started for.
  ///   - place: The place of the display it captures.
  public init(
    generation: UInt32,
    display: UInt32,
    width: UInt32,
    height: UInt32,
    region: Region? = nil,
    answers: UInt32 = 0,
    place: UInt32 = 0
  ) {
    self.generation = generation
    self.display = display
    self.width = width
    self.height = height
    self.region = region
    self.answers = answers
    self.place = place
  }

  init(from reader: inout ByteReader) throws(WireError) {
    generation = try reader.u32()
    display = try reader.u32()
    width = try reader.u32()
    height = try reader.u32()
    region = try Region.read(from: &reader)
    answers = try reader.u32()
    place = try reader.u32()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(generation)
    writer.u32(display)
    writer.u32(width)
    writer.u32(height)
    Region.write(region, to: &writer)
    writer.u32(answers)
    writer.u32(place)
  }
}
