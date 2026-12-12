import EchoLink
import EchoViewer

/// A visit's files and input: made fresh for it, and let go a moment after it, so a late copy still lands.
extension Visit {
  // A last copy made there arrives after the let go a disconnect sends, within this.
  private static let lastCopy = Duration.milliseconds(500)
  // A copy that came by itself as the visit was left is let finish within this from leaving: the most that comes by
  // itself, 32 MiB, at the 1.1 MB/s measured over the internet.
  private static let lastFetch = Duration.seconds(30)

  // A visit's files, what it brings here and its input, made fresh for it, so a visit opened again or paired again
  // never sends on a closed queue, and what one brings lands only while it is the visit shown. Input reaches only the
  // files it was made with, so a late send from one left behind never reaches the next.
  func beginFilesAndInput() {
    guard let serial = state.opened?.serial else {
      return
    }
    let bringing = Bringing(folder: front.arriving()) { [weak self] files, since in
      await self?.place(files, since: since, from: serial) ?? false
    }
    let files = VisitFiles(
      takesDrops: { [weak self] in self.map { ViewerPresenter.takesDrops($0.current) } ?? false },
      bringing: bringing,
      clock: clock,
      input: { transfers, fetches in makeInput(pasting: transfers, lettingGo: fetches) },
      changed: { [weak self] in self?.redraw() }
    )
    files.covered = covered
    files.isKey = isKey
    self.files = files
    input = files.input
  }

  // The visit's input, which sends only while it is the newest made.
  private func makeInput(pasting transfers: Transfers, lettingGo fetches: Fetches) -> VisitInput {
    let made = state.beginInput()
    return VisitInput(
      clipboard: front.clipboard(),
      pasting: { await VisitFiles.paste($0, on: transfers) },
      held: front.surface.held,
      send: { [weak self] message in
        guard let self, self.state.sends(input: made) else {
          return
        }
        if case .letGo = message {
          fetches.letGo(since: self.input?.count ?? 0)
        }
        self.session?.send(message)
      }
    )
  }

  // The ended visit's files give way to fresh ones as it is opened again, its brought files kept until its last fetch
  // is done, as when a visit is left.
  func renewFilesAndInput() {
    files?.end()
    drain(files, sessions: nil, left: nil)
    beginFilesAndInput()
  }

  // Lets the files of a visit left go once a copy that came by itself as it was left has come, then its sessions, then
  // what it brought, so a late copy still lands. Returns what does it, done once all is let go.
  @discardableResult
  func drain(_ files: VisitFiles?, sessions: Task<Void, Never>?, left: Int?) -> Task<Void, Never> {
    let (fetches, folder) = (files?.fetches, files?.folder)
    fetches?.leave()
    drainingVisits += 1
    // Unstructured: the old session ends a moment later, or once a copy that came by itself has come; a new visit
    // doesn't wait for it.
    return Task { [weak self, clock] in
      try? await clock.sleep(for: Self.lastCopy)
      await withTaskGroup(of: Void.self) { group in
        group.addTask { await fetches?.settled() }
        group.addTask { try? await clock.sleep(for: Self.lastFetch - Self.lastCopy) }
        await group.next()
        group.cancelAll()
      }
      sessions?.cancel()
      await sessions?.value
      folder?.clear()
      self?.drainingVisits -= 1
      self?.state.drained(left: left)
    }
  }

  // What came from the other Mac goes on this device's clipboard only from the visit it came in, or the one just left,
  // while that visit may write there, and only when nothing was copied here since the clipboard read `since`.
  private func place(_ files: ClipboardFiles, since: Int, from serial: Int) -> Bool {
    guard state.writesCopy(from: serial), let input, input.count == since else {
      return false
    }
    return input.write(files)
  }
}
