<img src="Resources/Potoo.png" width="96" alt="Potoo logo">

# Potoo

A calm Mac app for reviewing GitHub pull requests.

A potoo is a bird with huge eyes that sits very still and watches.

## What it does

- An inbox of your PRs, with saved filters and notifications.
- Several PRs open at once, each in its own tab.
- Unified and split diffs, with comments, suggestions and viewed marks shared with github.com.
- Comments that wait on your Mac until you send the review.
- Stacked PRs, CI checks with logs, approve, and squash and merge.
- A viewer for local repositories, their branches and their uncommitted changes.
- Six themes, each dark and light.

## Install

You need macOS 14 or newer, on Apple silicon or Intel.

With [Homebrew](https://brew.sh), which downloads the ready-made app:

```sh
brew tap aniket-hue/potoo https://github.com/aniket-hue/potoo
brew install aniket-hue/potoo/potoo
potoo
```

Or build it yourself from the project folder, with Xcode 16 or newer or its command line tools:

```sh
sh build.sh && open Potoo.app
```

It was last built with Swift 6.4, and older versions are not tested.

## Connect GitHub

Open Settings (⌘,), choose GitHub, and paste a [classic token](https://github.com/settings/tokens/new?scopes=repo,read:org&description=Potoo%20for%20Mac) with the `repo` and `read:org` scopes.
If your organization uses single sign-on, authorize the token for it.
Fine-grained tokens can read and review PRs, but GitHub gives them no notifications.

The token stays in your Mac's Keychain and is sent only to GitHub.
Potoo has no server and collects nothing.

## Known problems

- In a pull request with long files, choosing a file in the sidebar can scroll to the wrong place.

## Contributing

There are no dependencies: plain Swift and SwiftUI in `Sources`, built by `build.sh`.
Read [Design.md](Design.md) before changing the interface.

## License

The code is under the [MIT license](LICENSE).

- Interface icons: [Solar Icon Set](https://github.com/480-Design/Solar-Icon-Set) by 480 Design, [CC BY 4.0](Resources/Solar-LICENSE.txt), converted to PNG.
- Fonts: DM Mono, DM Sans and Geist, [SIL Open Font License](Resources/Fonts-OFL.txt).

Potoo is not made by or connected to GitHub.
