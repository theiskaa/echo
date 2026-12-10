import SwiftUI

/// A row's words and its control: side by side where both fit whole on one line, the words at the leading edge and the
/// control at the trailing one, both centred on the row's height; otherwise the control under the words, what shows of
/// it starting where they do (``HorizontalAlignment/visibleLeading``). Words with no control take the row's width. The
/// two stay the same views either way, so a field in either keeps its focus and its text as the row changes between
/// the two. The row is never wider than it is offered: a control wider than the row has the row's width under the
/// words, and shrinks or is cut there.
struct BesideOrUnderLayout: Layout {
  /// The least room between the words and the control beside them.
  let gap: CGFloat
  /// Between the words and the control under them.
  let spacing: CGFloat

  /// Whether words `words` wide and a control `control` wide fit side by side, `gap` apart, in `width`.
  static func fitsBeside(words: CGFloat, control: CGFloat, gap: CGFloat, in width: CGFloat) -> Bool {
    words + gap + control <= width
  }

  /// How wide a control stands under the words: as wide as it asks, or, where that is past the row's trailing edge,
  /// the room from where it starts to that edge.
  ///
  /// - Parameters:
  ///   - control: The width the control asks for.
  ///   - indent: How far in from the row's leading edge the control starts.
  ///   - width: The row's width.
  /// - Returns: The control's width.
  static func widthUnder(control: CGFloat, indent: CGFloat, in width: CGFloat) -> CGFloat {
    min(control, max(width - indent, .zero))
  }

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let frames = frames(in: proposal.width, subviews: subviews)
    let union = frames.reduce(CGRect.zero) { $0.union($1) }
    return CGSize(width: union.maxX, height: union.maxY)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for (subview, frame) in zip(subviews, frames(in: bounds.width, subviews: subviews)) {
      subview.place(
        at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
        proposal: ProposedViewSize(frame.size)
      )
    }
  }

  // Where the words and the control, if there is one, stand in a row `width` wide, from its top leading corner. Offered
  // no width, or an endless one, the row is as wide as the two side by side.
  private func frames(in width: CGFloat?, subviews: Subviews) -> [CGRect] {
    guard let words = subviews.first else {
      return []
    }
    let wordsWidth = words.sizeThatFits(.unspecified).width
    guard let control = subviews.dropFirst().first else {
      let room = width.flatMap { $0.isFinite ? $0 : nil } ?? wordsWidth
      let wordsSize = words.sizeThatFits(ProposedViewSize(width: room, height: nil))
      return [CGRect(origin: .zero, size: CGSize(width: room, height: wordsSize.height))]
    }
    let controlWidth = control.sizeThatFits(.unspecified).width
    let room = width.flatMap { $0.isFinite ? $0 : nil } ?? wordsWidth + gap + controlWidth
    guard Self.fitsBeside(words: wordsWidth, control: controlWidth, gap: gap, in: room) else {
      let proposal = ProposedViewSize(width: room, height: nil)
      let wordsDimensions = words.dimensions(in: proposal)
      let indent =
        wordsDimensions[HorizontalAlignment.visibleLeading]
        - control.dimensions(in: proposal)[HorizontalAlignment.visibleLeading]
      let controlSize = control.sizeThatFits(ProposedViewSize(width: max(room - indent, .zero), height: nil))
      return [
        CGRect(origin: .zero, size: CGSize(width: room, height: wordsDimensions.height)),
        CGRect(
          x: indent,
          y: wordsDimensions.height + spacing,
          width: Self.widthUnder(control: controlSize.width, indent: indent, in: room),
          height: controlSize.height
        ),
      ]
    }
    let wordsSize = words.sizeThatFits(ProposedViewSize(width: room - gap - controlWidth, height: nil))
    let controlSize = control.sizeThatFits(ProposedViewSize(width: room - gap - wordsSize.width, height: nil))
    let height = max(wordsSize.height, controlSize.height)
    return [
      CGRect(origin: CGPoint(x: .zero, y: (height - wordsSize.height) / 2), size: wordsSize),
      CGRect(
        origin: CGPoint(x: room - controlSize.width, y: (height - controlSize.height) / 2),
        size: controlSize
      ),
    ]
  }
}
