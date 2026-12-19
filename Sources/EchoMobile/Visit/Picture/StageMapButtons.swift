#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// The two round buttons in the map's place while Echo's keyboard is up and the view is zoomed (``ZoomMap``): Show
  /// Map, which brings the map back until the keyboard goes, and Back to Last Click, which moves only the view to where
  /// the person last clicked, never the Mac's pointer. On the overlay chips' ground, as the map is, each reachable
  /// across ``ZoomHintLook/reach``.
  final class StageMapButtons: UIView {
    /// The person tapped Show Map.
    var showMap: () -> Void = {}
    /// The person tapped Back to Last Click.
    var backToClick: () -> Void = {}
    private let map = UIButton(type: .system)
    private let back = UIButton(type: .system)

    /// Creates the buttons, hidden.
    init() {
      super.init(frame: .zero)
      for (button, symbol, name) in [
        (map, ZoomHintLook.showMapSymbol, MobileWords.showMap),
        (back, ZoomHintLook.backToClickSymbol, MobileWords.backToClick),
      ] {
        button.setImage(UIImage(systemName: symbol), for: .normal)
        button.tintColor = UIColor(ZoomHintLook.ink)
        button.backgroundColor = UIColor(ZoomHintLook.ground)
        button.layer.cornerRadius = ZoomHintLook.button / 2
        button.layer.cornerCurve = .continuous
        button.accessibilityLabel = name
        button.isHidden = true
        addSubview(button)
      }
      map.addAction(UIAction { [weak self] _ in self?.showMap() }, for: .primaryActionTriggered)
      back.addAction(UIAction { [weak self] _ in self?.backToClick() }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// Shows the buttons asked for, Show Map in the corner and Back to Last Click beside it, or beside the map where it
    /// shows, their trailing edge at `corner`'s x and their top at its y.
    ///
    /// - Parameters:
    ///   - showsMap: Whether Show Map shows.
    ///   - showsBack: Whether Back to Last Click shows.
    ///   - corner: The top trailing corner they stand at, on the stage.
    func show(map showsMap: Bool, back showsBack: Bool, corner: CGPoint) {
      let side = ZoomHintLook.button
      let gap = ZoomHintLook.mapInset
      let count = CGFloat([showsMap, showsBack].filter { $0 }.count)
      let width = count * side + max(.zero, count - 1) * gap
      frame = CGRect(x: corner.x - width, y: corner.y, width: width, height: side)
      map.isHidden = !showsMap
      back.isHidden = !showsBack
      back.frame = CGRect(x: .zero, y: .zero, width: side, height: side)
      map.frame = CGRect(x: width - side, y: .zero, width: side, height: side)
    }

    /// Hides both.
    func hide() {
      map.isHidden = true
      back.isHidden = true
    }

    /// Whether a finger at `point` of the stage lands on a button that shows, in its reach (``OverlayReach``).
    ///
    /// - Parameter point: The point, on the stage.
    /// - Returns: Whether it does.
    func reaches(_ point: CGPoint) -> Bool {
      [map, back].contains { button in
        let reach = OverlayReach.frame(convert(button.frame, to: superview), in: superview?.bounds)
        return !button.isHidden && reach.contains(point)
      }
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
      guard let superview else {
        return false
      }
      return reaches(convert(point, to: superview))
    }
  }
#endif
