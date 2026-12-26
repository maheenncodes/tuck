# How Tuck is built

This follows from the [specification](spec/README.md). The spec asks for four things that shape the code:

| The spec says | So the code has |
|---|---|
| Rules must be testable without windows or the clipboard | All decisions in one part that knows nothing about the Mac |
| Private items, pasting and permissions depend on macOS | One small part that talks to macOS, with no decisions about the product |
| The list, the add window, pasting and Settings are separate journeys | One folder and one controller for each journey |
| Nothing is sent, logged or watched | No code for it anywhere, and a test that checks |

## Three parts

```
Tuck (starts the app)     Pictures (draws the screens to files)
            \               /
             TuckApp        screens, and a controller for each journey
                |
             TuckMac        private items, clipboard, keys, text cursor, permission
                |
             TuckCore       the rules: items, search, list, editor, shortcuts
```

Each part may use the ones below it, never the ones above. `UpkeepTests` checks this.

### TuckCore: the rules

| File | Decides |
|---|---|
| `SavedItem` | What a saved item is, and how the list shows it |
| `Guess` | Link, command or text, and which names sound secret |
| `Library` | Saving, changing, deleting and undoing. Writes the file. |
| `PrivateFile` | Writing a file that only the user can read, and keeping a damaged one |
| `SecretStore` | What the library needs from a place that keeps private items |
| `Search` | What matches, and in which order |
| `ListModel` | Everything the list does: search, highlight, keys, undo, the "Saved" and "Copied" marks |
| `EditorModel`, `PasswordSwitch` | Everything the add and edit window does |
| `PasswordLock` | When to ask for Touch ID |
| `PasteRules` | What exactly is pasted, and when pasting would work |
| `PasteGuide` | The permission's name and steps for each macOS version |
| `Placement` | Where the list goes, so it is always on screen |
| `Shortcut`, `KeyPress`, `AppSettings` | Shortcuts, keys and remembered settings |

### TuckMac: talking to macOS

`Vault` (private items, locked with the security chip), `Keychain` (the same for Macs without one), `Clipboard` (reading), `Paster` (paste, then put the user's copy back; clear a copied private item), `Keyboard`, `GlobalShortcuts`, `TextCursor`, `PastePermission`, `TouchID`, `LoginItem`.

### TuckApp: what the user sees

| Folder | Has |
|---|---|
| `App` | `TuckController`, which connects the journeys, the menus and `SystemStatus` |
| `List` | The dropdown |
| `Editor` | The add and edit window |
| `Pasting` | What happens after choosing an item, and the message when something went wrong |
| `Settings` | Settings, the welcome screen and turning on one-step pasting |
| `Shared` | Panels, colours, the logo and `StartingPoint` |
| `Pictures` | The made-up data for drawing every screen, with `swift run Pictures` |

## How a paste travels

1. `GlobalShortcuts` hears ⌘⇧V. `TuckController` tells `ListController` to open.
2. `StartingPoint` remembers the app the user is in and where their text cursor is.
3. `ListModel` handles typing and keys. Enter gives the action `.choose(item)`.
4. `PasteController` gets the text from `Library`, waits until the user's app is in front, and asks `Paster` to paste.
5. `Paster` presses ⌘V, then puts back what was on the clipboard.

With one-step pasting off, `Paster` only copies. The row says "Copied" and the list closes.

## The demo and the installer window

`design` has what draws them. `design/demo/make.sh` makes `docs/demo.gif`, and `design/installer/make.sh` makes the files in `Resources/Installer`. `scripts/make-dmg.sh` puts those in the download.

## Rules of thumb

- **Views draw, models decide.** A view has no rule in it that a test would want to check.
- **Controllers own one window each** and share nothing. They report back to `TuckController` through closures.
- **Save first, then show.** `Library` changes what is on screen only after the file is written.
- **Some names are in saved data,** so changing them would lose it: the folder and file name, the app id, the Keychain service, and the names inside the JSON files.
- **"Private" on screen is `password` in the code** and in saved data. They mean the same thing: an item whose content is in the `SecretStore`.
