# Tuck

A small Mac menu bar app for text you paste all the time: links, commands and passwords. Save it once, press ⌘⇧V in any app, and pick it from the list.

![Tuck's dropdown](pictures/01-dropdown-light.png)

## What it does

- **⌘⇧V** opens your saved strings next to the cursor. Type to search, press Enter to paste.
- **⌘⇧S** saves what you just copied.
- Pastes plain text, then puts back what was on your clipboard.
- Keeps password contents in the macOS Keychain, on this Mac only. The list shows dots.
- Makes no network calls, and does not watch your clipboard.

Pasting in one step needs a macOS permission, because macOS requires it before an app can press ⌘V for you. It is called Accessibility up to macOS 26, Device Control and Data Access in 27.0 to 27.2, and System & App Protection Override from 27.3. Tuck shows the steps for your version. Those for macOS 27 have not been tried on a real Mac yet. Without it, Tuck copies the string and you press ⌘V.

## Install

You need macOS 14 or later. Run these in Terminal, in order.

1. Install Apple's command line tools, if you don't have them. Full Xcode is not needed.

   ```bash
   xcode-select --install
   ```

2. Download the code into a `tuck` folder in your home folder. While this repository is private, this needs the [GitHub CLI](https://cli.github.com), signed in to an account that can see it.

   ```bash
   gh repo clone maheenncodes/tuck ~/tuck
   ```

3. Build Tuck and put it in Applications.

   ```bash
   ~/tuck/scripts/install.sh
   ```

Tuck opens when this finishes. Look for its icon in the menu bar, near the Wi-Fi icon. From then on, open it from Applications or Spotlight like any other app.

If you downloaded the code to a different folder, use that folder instead of `~/tuck`.

### Update

```bash
cd ~/tuck && git pull && ./scripts/install.sh
```

Your saved strings stay. Tuck is signed for your own Mac only, so after an update that changes the app you need to turn on one-step pasting again in its Settings.

## Work on it

Run these from inside the project folder, for example after `cd ~/tuck`.

| Command | What it does |
|---|---|
| `./scripts/build-app.sh` | Builds `.build/Tuck.app` without opening it |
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
