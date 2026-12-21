# Contributing to Echo

If you had to read a step twice, tell us where you got stuck. If you found a bug, a few steps
we can follow to reproduce it are a big help. You can also send a fix, improve the
[user guide](docs/using-echo.md) or add a test.

Please follow our [code of conduct](CODE_OF_CONDUCT.md). If you think you've found a security or
privacy issue, [email us privately](SECURITY.md) before sharing any details or code in public.

## Should I open an issue first?

For a typo or a small fix, go straight to a pull request.

For a bug, check [Getting help](SUPPORT.md) and [search the issues](https://github.com/theiskaa/echo/issues).
If someone has already reported it, add anything that helped you narrow it down.

For a new feature or a change to pairing, permissions or the messages devices exchange,
[open an issue](https://github.com/theiskaa/echo/issues/new/choose) first. Tell us what you're
trying to do and where Echo gets in the way. We can talk through compatibility and trade-offs
before you spend time on the implementation.

## Working on the code

1. Fork [theiskaa/echo](https://github.com/theiskaa/echo), clone your fork and start a branch
   from the latest `main`.
2. Use the [architecture guide](docs/architecture.md) to find the code you need. The
   [development guide](docs/development.md) shows you how to build Echo and run the tests.
3. Add a test for the behaviour you're changing. For a bug, run it before and after the fix so
   you know it catches the problem. Update the guide if the steps a person follows have changed.

For example, suppose you stop scrolling on a slow connection but still see old frames arriving.
Start with [FrameScheduleTests](Tests/EchoHostTests/Policy/FrameScheduleTests.swift). You can
recreate the timing of the captures and acknowledgments on one Mac, then check which frame Echo
sends next.

When we have to make a trade-off, we put low latency first, followed by a sharp picture, low
resource use and a simple design. Echo uses Apple frameworks and has no external package dependencies.

## Sending a pull request

Open the pull request against `main` and link the issue if there is one. Tell us what went wrong,
why you chose this approach and what you left for another change. Keep unrelated work in separate
pull requests.

| If you changed… | Tell us how you checked it |
| --- | --- |
| Documentation | Which links, labels and commands you checked |
| Swift code | Which test covers the change and how the [local checks](docs/development.md#local-checks) went |
| Something people see or interact with | What you saw before and after on two Macs and any affected mobile devices |
| Frame timing, latency or input | [Measurements](docs/development.md#measuring-performance) before and after on the same setup |
| Messages exchanged between devices | Which versions work together and where to find the fixtures and tests |

If you only have one Mac, say what still needs a second device. A maintainer can help check it.
Use sample data in screenshots, and look over your changes for personal details, local paths,
signing files or generated output before you submit.

Maintainers review each change and run additional checks before merging. Contributions are covered
by Echo's [MIT license](LICENSE).
