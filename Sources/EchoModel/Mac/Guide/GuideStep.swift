/// One step of the permission guide's checklist, as the person reads it and VoiceOver speaks it.
public struct GuideStep: Equatable, Sendable, Identifiable {
  /// Where the step stands.
  public enum State: Equatable, Sendable {
    /// Echo saw it done.
    case done
    /// The step to do now: the lit one.
    case current
    /// A step after the one to do now.
    case later
  }

  /// Its identity in the list. The step that holds Echo's icon keeps one as the steps change, so a drag of it under
  /// way goes on.
  public var id: String
  /// Its place in the list, from 1.
  public var number: Int
  /// What to do: "Turn on Echo's switch".
  public var text: String
  /// A quieter line under it: what comes with it; nil for none.
  public var detail: String?
  /// What stands under Echo's icon in the step that drags it: the other way to do it. Nil in a step without the icon.
  public var iconCaption: String?
  /// Where it stands.
  public var state: State
  /// The step as one sentence: "Step 2, now, Turn on Echo's switch, macOS may ask for your password."
  public var accessibilityLabel: String

  /// Creates the step.
  public init(
    id: String,
    number: Int,
    text: String,
    detail: String? = nil,
    iconCaption: String? = nil,
    state: State,
    accessibilityLabel: String
  ) {
    self.id = id
    self.number = number
    self.text = text
    self.detail = detail
    self.iconCaption = iconCaption
    self.state = state
    self.accessibilityLabel = accessibilityLabel
  }
}
