import EchoWire

@testable import EchoMobile

/// The stage's covers driven as the pane drives them, for a test: generations start, each standing a still of the
/// picture last drawn where its own generation showed it, unless the still can't be made; their pictures draw and the
/// layer fades in. After each step it can say how much of the display nothing covers, on a grid of cells, counting the
/// layer only once it shows fully, and how old the oldest picture showing in a still is, in steps.
struct CoverScript {
  /// The cells across and down the display the coverage is counted on.
  static let across = 48
  static let down = 30

  /// The covers.
  private(set) var cover = StillCover<Int>()
  /// The picture last drawn, its part, and the step it was drawn at.
  private(set) var drawn: (picture: Int, region: Region?, at: Int)?
  /// When each still's picture was drawn, by picture.
  private var drawnAt: [Int: Int] = [:]
  // The generation started last, its part, and whether its first picture was drawn.
  private var started: (generation: Int, region: Region?, drew: Bool)?
  // The fade under way, by the still stood it is for.
  private var fading: Int?
  private var generation = 0
  private var pictures = 0
  /// The steps taken.
  private(set) var step = 0

  /// Whether a fade in is under way.
  var fades: Bool {
    fading != nil
  }

  /// Whether a generation started whose pictures can still draw.
  var draws: Bool {
    started != nil
  }

  /// A generation of `region` starts; the still of the picture last drawn stands unless `fails`.
  mutating func start(_ region: Region?, fails: Bool = false) {
    step += 1
    generation += 1
    let still = fails ? nil : drawn
    cover.stand(still?.picture, region: still?.region)
    // The stage places the layer at once for the part shown so far, then for the new generation's.
    cover.place(cover.region)
    cover.place(region)
    started = (generation, region, false)
    fading = nil
  }

  /// A picture of the generation started last is drawn: its first fades the layer in.
  mutating func draw() {
    step += 1
    guard let started else {
      return
    }
    pictures += 1
    drawn = (pictures, started.region, step)
    drawnAt[pictures] = step
    if !started.drew {
      self.started?.drew = true
      fading = cover.firstDrawn()
    }
  }

  /// The fade under way ends.
  mutating func fadeEnds() {
    step += 1
    if let fading {
      cover.faded(fading)
    }
    fading = nil
  }

  /// The visit carries on in a new session.
  mutating func carryOn() {
    step += 1
    cover.carryOn()
  }

  /// The cells of the display nothing covers.
  var uncovered: Int {
    var cells = 0
    for row in 0..<Self.down {
      for column in 0..<Self.across {
        if !covers(column, row) {
          cells += 1
        }
      }
    }
    return cells
  }

  /// How many steps ago the oldest picture showing in a still was drawn; nil while none shows.
  var stillAge: Int? {
    var shown: [Int] = []
    if cover.showsWhole, let whole = cover.whole {
      shown.append(whole)
    }
    if let before = cover.before {
      shown.append(before.still)
    }
    return shown.compactMap { drawnAt[$0] }
      .min()
      .map { step - $0 }
  }

  // Whether anything covers the middle of a cell.
  private func covers(_ column: Int, _ row: Int) -> Bool {
    let x = (Double(column) + 0.5) / Double(Self.across)
    let y = (Double(row) + 0.5) / Double(Self.down)
    if cover.showsWhole {
      return true
    }
    if let before = cover.before, Self.holds(before.region, x, y) {
      return true
    }
    return cover.live == .shown && drawn != nil && Self.holds(cover.region, x, y)
  }

  // Whether a part of the display, nil for all of it, holds a point, as shares of the display.
  private static func holds(_ region: Region?, _ x: Double, _ y: Double) -> Bool {
    guard let region else {
      return true
    }
    let left = Pointer.share(region.x)
    let top = Pointer.share(region.y)
    return x >= left && x < left + Pointer.share(region.width) && y >= top && y < top + Pointer.share(region.height)
  }
}
