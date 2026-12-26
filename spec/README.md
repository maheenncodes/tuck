# Tuck's specification

What Tuck does, written as [Gherkin](https://cucumber.io/docs/gherkin/reference/) scenarios. If the app and these files disagree, one of them has a bug.

| File | Journey |
|---|---|
| `01-first-launch.feature` | Opening Tuck for the first time |
| `02-save.feature` | Saving an item |
| `03-find.feature` | Opening the list and finding an item |
| `04-paste.feature` | Pasting it into another app |
| `05-change.feature` | Editing, deleting and undoing |
| `06-private-items.feature` | Passwords, keys and other text you keep hidden |
| `07-one-step-pasting.feature` | Giving the macOS permission |
| `08-menu-and-settings.feature` | The menu bar icon and Settings |
| `09-non-functional.feature` | Privacy, safety, speed, accessibility, compatibility and upkeep |

## How it is checked

- A scenario with no tag has an automated test with the same name. `UpkeepTests` fails if one is missing.
- `@picture` scenarios are checked by looking at the screens. `swift run Pictures` draws them all into `pictures/`, which is not kept in Git.
- `@manual` scenarios need the real app on a real Mac, so a person tries them before a release.
