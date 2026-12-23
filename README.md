# Tuck

A small Mac menu bar app for text you paste all the time: links, commands and passwords. Save it once, press ⌘⇧V in any app, and pick it from the list.

![Tuck's dropdown](pictures/01-dropdown-light.png)

## What it does

- **⌘⇧V** opens your saved strings next to the cursor. Type to search, press Enter to paste.
- **⌘⇧S** saves what you just copied.
- Pastes plain text, then puts back what was on your clipboard.
- Keeps password contents in the macOS Keychain, on this Mac only. The list shows dots.
- Makes no network calls, and does not watch your clipboard.

Pasting in one step needs Accessibility permission, because macOS requires it before an app can press ⌘V for you. Without it, Tuck copies the string and you press ⌘V.

## Install

Needs macOS 14 or later and Apple's command line tools (`xcode-select --install`). Full Xcode is not needed.

```bash
./scripts/install.sh
```

This closes Tuck if it is open, builds it, copies it to Applications and opens it. The app is signed for your own Mac only, so macOS asks for the Accessibility permission again after an update.

## Work on it

| Command | What it does |
|---|---|
| `./scripts/build-app.sh` | Builds `build/Tuck.app` without opening it |
| `./scripts/test.sh` | Runs the tests. Nothing appears on screen. |
| `swift run Pictures pictures` | Redraws every screen in `pictures/`, without opening a window |
| `swift format -i -r Sources Tests` | Formats the code |

| Folder | What is in it |
|---|---|
| `Sources/TuckCore` | Rules and storage: strings, search, clipboard, Keychain. No windows. |
| `Sources/TuckUI` | Windows and views. `AppController` joins them to the rules. |
| `Sources/Tuck` | Starts the app |
| `Sources/Pictures` | Draws the screens for review |
| `Tests/TuckCoreTests` | Tests for `TuckCore` |

## Where your data is

- Strings: `~/Library/Application Support/Tuck/strings.json`, readable only by your account. Password contents are never in it.
- Passwords: your login Keychain, under `io.github.maheenncodes.tuck.saved-password`.
- Settings: `~/Library/Preferences/io.github.maheenncodes.tuck.plist`.

The names come from before the app was called Tuck. Changing them would lose track of strings already saved.

## Licence

[MIT](LICENSE)
