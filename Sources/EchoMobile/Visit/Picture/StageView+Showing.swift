#if os(iOS)
  import EchoUI
  import UIKit

  extension StageView {
    /// What the stage does for its pane, which the pane keeps while the stage shows it.
    func showing() -> ShowingStage {
      ShowingStage(
        placed: { [weak self] in self?.placeLayer() },
        stands: { [weak self] in
          self.flatMap { $0.window == nil ? nil : $0.convert($0.card.frame, to: nil) }
        },
        spans: { [weak self] in self?.spans($0) ?? .zero },
        switched: { [weak self] in self?.switched() ?? false },
        zoom: { [weak self] in self?.zoom(to: $0, middle: $1, by: $2) ?? .noStage },
        fills: { [weak self] in self?.flies(filling: $0) },
        rested: { [weak self] in self?.fingerRests() },
        followCaret: { [weak self] in self?.follow(caret: $0) },
        shapes: { [weak self] shape in
          self?.pane?.input.shaped(shape, at: .seconds(CACurrentMediaTime()))
          self?.marks.look(shape)
        },
        share: { [weak self] items in
          if let self {
            ShareFiles.present(items, over: self) { [weak self] up in
              self?.pane?.sharing(up)
            }
          }
        }
      )
    }

    // The whole display flies from where it shows on the glass now to where the page has it once laid out.
    private func flies(filling fills: Bool) {
      guard let window, let shown = canvas.layer.presentation(), let glass = window.layer.presentation() else {
        return
      }
      // As a pinch shows it, which transforms what the picture's view holds and not the view.
      let pinched = PinchTransform.frame(
        under: CATransform3DGetAffineTransform(shown.sublayerTransform),
        size: shown.bounds.size
      )
      let from = shown.convert(pinched, to: glass)
      // A zoom still settling would rest in the room it was let go in.
      stopZoom()
      if fills {
        mapStays()
      }
      flight.begins(in: window, fills: fills, reduced: marks.reduceMotion, from: from) { [weak self] in
        self?.onGlass(CGRect(x: 0, y: 0, width: 1, height: 1))
      }
    }
  }
#endif
