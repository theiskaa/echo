import Testing

@testable import EchoHost

struct UnlockDoorTests {
  @Test("the door opens only at this account's own lock screen with leave and control, and the viewer hears changes")
  func opensAndTells() {
    var door = UnlockDoor(granted: true, controls: true, lidClosed: false)
    #expect(door.news() == nil)
    door.locked = true
    #expect(!door.isOpen)
    #expect(door.news() == nil)
    door.atLockScreen = true
    #expect(door.isOpen)
    #expect(door.news() == true)
    #expect(door.news() == nil)
    door.controls = false
    #expect(door.news() == false)
    door.controls = true
    #expect(door.news() == true)
    door.locked = false
    #expect(!door.isOpen)
    #expect(door.news() == nil)
  }

  @Test("the door stays shut while the session waits for the one it replaced to let go, and opens as it takes input")
  func shutUntilTaking() {
    var door = UnlockDoor(
      locked: true,
      atLockScreen: true,
      granted: true,
      controls: true,
      taking: false,
      lidClosed: false
    )
    #expect(!door.isOpen)
    #expect(door.news() == nil)
    door.taking = true
    #expect(door.news() == true)
  }

  @Test("the door stays shut until the lid is read, and while it is closed with nothing keeping the Mac awake")
  func shutByTheLid() {
    var door = UnlockDoor(locked: true, atLockScreen: true, granted: true, controls: true)
    #expect(!door.isOpen)
    door.lidClosed = false
    #expect(door.isOpen)
    door.lidClosed = true
    #expect(!door.isOpen)
  }
}
