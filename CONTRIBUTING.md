# Contributing to Echo

A clear bug report, a correction to the [user guide](docs/using-echo.md) or a test that reproduces
a problem is a useful contribution. You can get started with one Mac. Please follow the
[code of conduct](CODE_OF_CONDUCT.md).

## Choose a change

- **Found a bug?** [Check the troubleshooting guide](SUPPORT.md), then
  [search existing issues](https://github.com/theiskaa/echo/issues). If you can reproduce it,
  include the smallest set of steps that shows the problem.
- **Found a security or privacy issue?** [Report it privately](SECURITY.md) before posting code or
  details anywhere public.
- **Fixing a typo or a small, well-defined bug?** Open a pull request directly.
- **Proposing a feature or a change to pairing, permissions or message formats?**
  [Open an issue](https://github.com/theiskaa/echo/issues/new/choose) to discuss the use case,
  compatibility and trade-offs before investing in the implementation.

Echo prioritizes low latency, then a sharp picture, low resource use and a simple design. Explain
the trade-off if a change helps one of these at the expense of another. Echo uses Apple frameworks
and has no external package dependencies.

## Make the change

1. Fork [theiskaa/echo](https://github.com/theiskaa/echo), clone your fork and create a branch
   from the latest `main`. Keep unrelated changes in separate pull requests.
2. Find the responsible module in the [architecture guide](docs/architecture.md). Follow the
   [development guide](docs/development.md) to build and run tests from a public checkout.
3. Write a test for the behaviour that changes. For a bug, check that the test fails before the
   fix and passes afterwards. Update the relevant instructions when a workflow changes.

For example, if a slow connection leaves the Mac sending stale pictures, start with
[FrameScheduleTests](Tests/EchoHostTests/Policy/FrameScheduleTests.swift). Exercise the sequence
of captures and acknowledgments there before changing the encoder or adding a setting.

## What reviewers look for

For documentation alone, check the affected pages. For code changes, include the evidence that applies.

| Change | Evidence to include |
| --- | --- |
| Documentation | Check the links, labels and any commands you changed |
| Swift code | Run the [local checks](docs/development.md#local-checks) and identify the regression test |
| A visible or interactive change | Describe the before and after on two Macs and on affected mobile devices. Use sample data in screenshots |
| Frame pacing, latency or input | Include [measurements](docs/development.md#measuring-performance) before and after on the same setup |
| Messages exchanged between devices | Explain version compatibility and include corresponding fixtures and tests |

If you can't run a device check, say which part still needs verification so a maintainer can help.
A passing unit test alone can't tell us how a change feels over a real connection.

## Open a pull request

Target `main`. Describe the problem, why you chose this fix and what you deliberately left out.
Link the issue if there is one. List the checks you ran and their results. Review your diff for
unrelated formatting, local paths, personal data, signing material and generated files.

Maintainers review the change and run additional checks before merging. Keep follow-up commits
focused on review feedback. Contributions are made under Echo's [MIT license](LICENSE).
