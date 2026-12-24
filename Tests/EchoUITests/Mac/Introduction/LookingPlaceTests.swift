#if os(macOS)
  import Testing

  @testable import EchoUI

  struct LookingPlaceTests {
    // What the rows are to the list as it goes from one state to the next, each named by its title.
    private func seen(_ states: MacDevicesState...) -> [[String: String]] {
      var place = LookingPlace()
      return states.map { state in
        place = place.after(state.rows)
        let rows = place.placed(state.rows)
        return Dictionary(uniqueKeysWithValues: rows.map { ($0.title, $0.id) })
      }
    }

    private func found(_ names: String..., notice: MacDevicesState.Notice? = nil) -> MacDevicesState {
      PreviewStates.variant(PreviewStates.introductionFound) { devices in
        devices.macs = names.compactMap { name in devices.macs.first { $0.mac.name == name } }
        devices.notice = notice
      }
    }

    @Test("the first Mac found has the looking row's place, and every other row is its own")
    func firstMac() {
      let seen = seen(PreviewStates.introductionDevices, found("Studio"), found("Studio", "MacBook Air"))
      #expect(seen[0].values.elementsEqual([LookingPlace.id]))
      #expect(seen[1] == ["Studio": LookingPlace.id])
      #expect(seen[2] == ["Studio": LookingPlace.id, "MacBook Air": "air"])
    }

    @Test("once the Mac in the looking row's place goes or is no longer first, no other row takes its identity")
    func leaves() {
      let looking = PreviewStates.introductionDevices
      let left = seen(looking, found("Studio", "MacBook Air"), found("MacBook Air"))
      #expect(left[2] == ["MacBook Air": "air"])
      let sorted = seen(looking, found("Studio"), found("MacBook Air", "Studio"))
      #expect(sorted[2] == ["Studio": LookingPlace.id, "MacBook Air": "air"])
      let never = seen(found("Studio", "MacBook Air"), found("MacBook Air"))
      #expect(never == [["Studio": "studio", "MacBook Air": "air"], ["MacBook Air": "air"]])
    }

    @Test("a notice that stays under the first Mac found keeps its own identity")
    func notice() throws {
      let cantLook = PreviewStates.introductionCantLook
      let title = try #require(cantLook.notice?.line.title)
      let seen = seen(cantLook, found("Studio", notice: cantLook.notice))
      #expect(seen[1][title] == seen[0][title])
      #expect(seen[1]["Studio"] == "studio")
    }
  }
#endif
