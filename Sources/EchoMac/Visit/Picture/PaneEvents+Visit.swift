import EchoFront

extension PaneEvents {
  /// The pane's events as the visit on the main window's card takes them. Without a visit to tell, as before this
  /// Mac's identity is read, nothing is told and no drop is taken.
  ///
  /// - Parameter visit: The visit, asked for as each event comes: it is made after the pane it shows on.
  /// - Returns: The events.
  static func telling(_ visit: @escaping () -> Visit?) -> PaneEvents {
    let files: () -> VisitFiles? = {
      let visit = visit()
      return visit?.files
    }
    let tell: ((Visit) -> Void) -> Void = { event in
      if let visit = visit() {
        event(visit)
      }
    }
    return PaneEvents(
      resized: { viewport in tell { $0.resize(viewport) } },
      event: { event in tell { $0.send(event) } },
      keepScale: { scale in tell { $0.keep(scale: scale) } },
      dragging: { over in
        let files = files()
        return files?.drag(over: over) ?? false
      },
      dragEnded: {
        let files = files()
        files?.drag(over: false)
      },
      dropped: { pasteboard, x, y in
        let files = files()
        files?.drop(x: x, y: y) { DropReader.dropped(on: pasteboard) }
      },
      watchingInput: { tell { $0.watchingInput() } },
      zoomed: { standing in tell { $0.zoomed(standing) } },
      noPicture: { tell { $0.pictureNeverDrew() } }
    )
  }
}
