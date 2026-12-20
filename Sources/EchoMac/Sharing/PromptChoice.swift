/// What the person has set on the prompt so far: control and Remember on, as the design has them, and Sound and Unlock
/// off, until they change one.
struct PromptChoice: Equatable {
  var control = true
  var remember = true
  var hear = false
  var unlock = false

  /// Whether Sound can be turned on: only for a device that will be remembered, as one let in once is asked each time
  /// it wants to hear.
  var offersHear: Bool {
    remember
  }

  /// Whether Unlock can be turned on: only for a device that will be remembered and may control this Mac, as one let
  /// in once, or one that only watches, never unlocks it.
  var offersUnlock: Bool {
    control && remember
  }

  /// Whether the device allowed may hear this Mac: only as chosen, and only where it can be.
  var hears: Bool {
    hear && offersHear
  }

  /// Whether the device allowed may unlock this Mac from its lock screen: only as chosen, and only where it can be.
  var unlocks: Bool {
    unlock && offersUnlock
  }
}
