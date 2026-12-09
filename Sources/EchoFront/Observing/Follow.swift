import Observation

/// Calls `apply` with what `read` returns now, and again after every change to what it read, until the returned
/// ``Following`` is stopped: how a front end, or a visit, follows observable state.
///
/// - Parameters:
///   - read: Reads the state.
///   - apply: Shows it.
/// - Returns: What stops it.
@MainActor
@discardableResult
package func follow<Value>(
  _ read: @escaping @MainActor () -> Value,
  apply: @escaping @MainActor (Value) -> Void
) -> Following {
  let following = Following()
  track(read, apply, following)
  return following
}

@MainActor
private func track<Value>(
  _ read: @escaping @MainActor () -> Value,
  _ apply: @escaping @MainActor (Value) -> Void,
  _ following: Following
) {
  guard following.isOn else {
    return
  }
  let value = withObservationTracking(read) {
    // Unstructured: observation calls back before the change; the new value is read on the next turn, unless the
    // following stopped meanwhile.
    Task { @MainActor in track(read, apply, following) }
  }
  apply(value)
}
