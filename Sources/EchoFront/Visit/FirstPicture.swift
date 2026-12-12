import EchoLink

/// How long a visit took to its first picture, by the marks it passed on the way, each a time counted from its dial
/// beginning, so what came before the dial is before zero. Its line gives the gaps for the log, with the kind of
/// interface the dial went over, as only a run over Wi-Fi counts toward what an open is judged against. Nothing of
/// the Mac is in it. Pure.
package struct FirstPicture: Equatable, Sendable {
  /// A moment on the way to a first picture, in the order they come.
  package enum Mark: Int, CaseIterable, Sendable {
    /// The person asked for the Mac.
    case asked
    /// The paired Macs were read.
    case listRead
    /// The dial began.
    case dialBegan
    /// The Mac let this device in.
    case letIn
    /// The Mac said its picture started.
    case streamStarted
    /// The first picture drew.
    case pictureDrawn

    // What the line calls the gap that ends at this mark.
    fileprivate var gap: String {
      switch self {
      case .asked: "asked"
      case .listRead: "list"
      case .dialBegan: "dial"
      case .letIn: "let in"
      case .streamStarted: "started"
      case .pictureDrawn: "drawn"
      }
    }
  }

  private var marks: [Mark: Duration] = [.dialBegan: .zero]
  private var interface: LinkInterface?
  private let carriedOn: Bool

  /// Starts counting as a dial begins.
  ///
  /// - Parameters:
  ///   - asked: How long before the dial the person asked for the Mac, where the ask is told apart from the dial.
  ///   - listRead: How long before the dial the paired Macs were read, where the ask waited for them.
  ///   - carriedOn: Whether the visit carries on with a paused picture, which shows meanwhile.
  package init(asked: Duration? = nil, listRead: Duration? = nil, carriedOn: Bool = false) {
    marks[.asked] = asked.map { .zero - $0 }
    marks[.listRead] = listRead.map { .zero - $0 }
    self.carriedOn = carriedOn
  }

  /// Whether the first picture drew, so the line is whole.
  package var isDrawn: Bool {
    marks[.pictureDrawn] != nil
  }

  /// Passes a mark; only the first time counts.
  ///
  /// - Parameters:
  ///   - mark: The mark.
  ///   - time: When, counted from the dial beginning.
  package mutating func pass(_ mark: Mark, at time: Duration) {
    if marks[mark] == nil {
      marks[mark] = time
    }
  }

  /// The link the Mac let this device in on says what its dial went over.
  ///
  /// - Parameter interface: The kind of interface; nil when the link can't say.
  package mutating func dialled(over interface: LinkInterface?) {
    self.interface = interface
  }

  /// The line for the log once the picture drew: the whole time from the first mark, what the dial went over, and the
  /// gap that ends at each mark passed, in milliseconds, as "First picture in 640 ms over Wi-Fi: list 12, dial 48,
  /// let in 9, started 410, drawn 161". A mark never passed leaves its gap out, and the next gap runs from the mark
  /// before it.
  package var line: String? {
    let passed = Mark.allCases.compactMap { mark in marks[mark].map { (mark: mark, at: $0) } }
    guard isDrawn, let first = passed.first, let last = passed.last else {
      return nil
    }
    let gaps = zip(passed, passed.dropFirst())
      .map { before, after in "\(after.mark.gap) \(Self.milliseconds(after.at - before.at))" }
      .joined(separator: ", ")
    let how = carriedOn ? ", carried on" : ""
    return "First picture in \(Self.milliseconds(last.at - first.at)) ms over \(over)\(how): \(gaps)"
  }

  private var over: String {
    switch interface {
    case .wifi: "Wi-Fi"
    case .cellular: "cellular"
    case .wired: "wired"
    case .other: "other"
    case nil: "unknown"
    }
  }

  private static func milliseconds(_ time: Duration) -> Int {
    Int(time / .milliseconds(1))
  }
}
