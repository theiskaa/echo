#if os(iOS)
  import EchoFront
  import UIKit

  /// VoiceOver's actions on the stage, each made once, as VoiceOver may hold on to one between its readings. Which of
  /// them it is offered is the stage's to say (``StageView/accessibilityCustomActions``).
  struct StageActions {
    /// Right Click at the pointer.
    let rightClick: UIAccessibilityCustomAction
    /// Start Drag at the pointer.
    let startDrag: UIAccessibilityCustomAction
    /// Drop, while the pad holds its button.
    let drop: UIAccessibilityCustomAction
    /// Show Map, as its button shows it.
    let showMap: UIAccessibilityCustomAction
    /// Back to Last Click, as its button goes there.
    let backToClick: UIAccessibilityCustomAction
    /// The ways to move the view while zoomed: up, down, left and right, each by most of what shows.
    let moves: [UIAccessibilityCustomAction]
    /// The ways to zoom: Zoom In and Zoom Out a step, Fit and Actual size, each as a key would; none until Fit's name
    /// is known.
    private(set) var zooms: [UIAccessibilityCustomAction] = []

    /// The actions of a stage.
    ///
    /// - Parameter stage: The stage.
    init(on stage: StageView) {
      rightClick = UIAccessibilityCustomAction(name: MobileWords.rightClickAction) { [weak stage] _ in
        stage?.rightClickAtPointer() ?? false
      }
      startDrag = UIAccessibilityCustomAction(name: MobileWords.startDragAction) { [weak stage] _ in
        stage?.startDragAtPointer() ?? false
      }
      drop = UIAccessibilityCustomAction(name: MobileWords.dropAction) { [weak stage] _ in
        stage?.dropAtPointer() ?? false
      }
      showMap = UIAccessibilityCustomAction(name: MobileWords.showMap) { [weak stage] _ in
        stage?.mapButtons.showMap()
        return true
      }
      backToClick = UIAccessibilityCustomAction(name: MobileWords.backToClick) { [weak stage] _ in
        stage?.backToClick() ?? false
      }
      let ways = [
        (MobileWords.moveViewUp, CGVector(dx: .zero, dy: -1)),
        (MobileWords.moveViewDown, CGVector(dx: .zero, dy: 1)),
        (MobileWords.moveViewLeft, CGVector(dx: -1, dy: .zero)),
        (MobileWords.moveViewRight, CGVector(dx: 1, dy: .zero)),
      ]
      moves = ways.map { name, way in
        UIAccessibilityCustomAction(name: name) { [weak stage] _ in stage?.moveView(way) ?? false }
      }
    }

    /// Makes the ways to zoom, the first time Fit's name is known.
    ///
    /// - Parameters:
    ///   - stage: The stage.
    ///   - fit: Fit's name, as the zoom hint names it.
    mutating func nameZooms(of stage: StageView, fit: String) {
      guard zooms.isEmpty else {
        return
      }
      zooms = [
        UIAccessibilityCustomAction(name: MobileWords.zoomIn) { [weak stage] _ in
          stage?.pane?.step(in: true) ?? false
        },
        UIAccessibilityCustomAction(name: MobileWords.zoomOut) { [weak stage] _ in
          stage?.pane?.step(in: false) ?? false
        },
        UIAccessibilityCustomAction(name: fit) { [weak stage] _ in stage?.zoom(to: .fit) == .zooms },
        UIAccessibilityCustomAction(name: MobileWords.actualSize) { [weak stage] _ in
          stage?.zoom(to: .zoomed(1)) == .zooms
        },
      ]
    }
  }
#endif
