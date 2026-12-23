import CoreGraphics

/// What changed in a picture, as tiles of 32 pixels: rectangles that overlap, within one capture or over several in a
/// row, count once, so a region redrawn by every capture of a scroll is that region, not that region many times.
struct ChangedArea: Equatable, Sendable {
  // Not measured: how well another size predicts a frame's bytes.
  private static let tile = 32

  private let width: Int
  private let height: Int
  // A bit a tile, row after row. As a set, a window's scroll took 55 to 130 µs to mark at each capture and 24 to 47 µs
  // to merge with one not yet sent, on a quieter and a busier M5 Pro; as bits it takes 0.3 µs and under 0.1 µs. Empty
  // until a tile is marked, and once the whole picture counts.
  private var tiles: [UInt64] = []
  private var whole: Bool

  /// What changed in a picture of this size.
  ///
  /// - Parameters:
  ///   - rects: The changed rectangles, in pixels; nil when nothing says, and the whole picture counts.
  ///   - width: The picture's width in pixels.
  ///   - height: Its height.
  init(_ rects: [CGRect]?, width: Int, height: Int) {
    self.width = width
    self.height = height
    whole = rects == nil
    for rect in rects ?? [] {
      add(rect)
    }
  }

  /// The pixels changed, a little more at the edges of the tiles, never more than the picture.
  var pixels: Int {
    guard !whole else {
      return width * height
    }
    let marked = tiles.reduce(0) { $0 + $1.nonzeroBitCount }
    return min(width * height, marked * Self.tile * Self.tile)
  }

  /// What changed in either.
  ///
  /// - Parameter other: What changed in a later picture of the same size.
  /// - Returns: Both together.
  func union(_ other: ChangedArea) -> ChangedArea {
    var both = self
    both.whole = whole || other.whole || width != other.width || height != other.height
    if both.whole {
      both.tiles = []
    } else if tiles.isEmpty {
      both.tiles = other.tiles
    } else {
      for (word, bits) in other.tiles.enumerated() {
        both.tiles[word] |= bits
      }
    }
    return both
  }

  private mutating func add(_ rect: CGRect) {
    guard !whole else {
      return
    }
    let bounds = CGRect(x: 0, y: 0, width: width, height: height)
    let inside = rect.intersection(bounds)
    guard !inside.isNull, !inside.isEmpty else {
      return
    }
    // The whole picture, as a scroll of a full-screen window gives, needs no tiles: a 4K screen has about 7,500.
    guard inside != bounds else {
      whole = true
      tiles = []
      return
    }
    let columns = (width + Self.tile - 1) / Self.tile
    let rows = (height + Self.tile - 1) / Self.tile
    if tiles.isEmpty {
      tiles = Array(repeating: 0, count: (rows * columns + UInt64.bitWidth - 1) / UInt64.bitWidth)
    }
    let left = Int(inside.minX) / Self.tile
    let right = (Int(inside.maxX.rounded(.up)) - 1) / Self.tile
    let top = Int(inside.minY) / Self.tile
    let bottom = (Int(inside.maxY.rounded(.up)) - 1) / Self.tile
    for row in top...bottom {
      mark(row * columns + left, through: row * columns + right)
    }
  }

  // A run of tiles in one row, a word of bits at a time.
  private mutating func mark(_ first: Int, through last: Int) {
    let words = first / UInt64.bitWidth...last / UInt64.bitWidth
    for word in words {
      let start = word * UInt64.bitWidth
      let fromFirst = UInt64.max << max(first - start, 0)
      let toLast = UInt64.max >> max(start + UInt64.bitWidth - 1 - last, 0)
      tiles[word] |= fromFirst & toLast
    }
  }
}
