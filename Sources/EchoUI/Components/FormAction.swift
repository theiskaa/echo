/// Words in a group that do something, such as a title's Look Again or a note's Open Settings: what they say, and
/// what they do.
struct FormAction {
  let title: String
  let perform: () -> Void
}
