<p align="center">
  <img src="docs/logo.png" width="128" height="128" alt="Tuck's icon: a note tucked into a pocket">
</p>

<h1 align="center">Tuck</h1>

<p align="center">
  <b>A free, open source snippet manager for Mac.</b><br>
  Save the commands, links and text you paste all the time, then paste them into any app.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-lightgrey?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Mac-Apple_silicon_%26_Intel-2456E8" alt="Apple silicon and Intel Macs">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-56D364" alt="MIT licence"></a>
</p>

<p align="center">
  <a href="https://github.com/maheenncodes/tuck/releases/latest/download/Tuck.dmg"><b>Download for Mac</b></a> ·
  <a href="#install">Install</a> ·
  <a href="https://maheenncodes.github.io/tuck/">Website</a> ·
  <a href="#how-to-use-it">How to use it</a> ·
  <a href="#is-it-safe-for-passwords">Is it safe for passwords?</a>
</p>

<p><img src="docs/demo.gif" width="100%" alt="Demo: instead of digging through notes for a command, Tuck saves it with ⌘⇧S and pastes it into Terminal with ⌘⇧V"></p>

Tuck lives in your menu bar. It is not a clipboard history app: it only keeps what you choose to save.

## How to use it

**Save something**

1. Select some text and copy it with **⌘C**.
2. Press **⌘⇧S**.
3. Give it a name and press Enter.

You can also open Tuck, click **+** and type it in.

**Paste it**

1. Click where you want the text, in any app.
2. Press **⌘⇧V**. Your saved items open next to your cursor.
3. Type a few letters to find the one you want, and press Enter.

What happens next depends on **one-step pasting**, which you can turn on or off:

| One-step pasting | When you pick an item |
|---|---|
| **On** | Tuck pastes it for you, then puts back whatever you had copied before. |
| **Off** | Tuck copies it, and you press **⌘V** to paste. |

It needs a macOS permission, because macOS asks before any app can press keys for you. The macOS warning sounds broad, but Tuck only uses the permission to press ⌘V and to open next to your cursor. Tuck shows you the steps in its Settings. The steps for macOS 27 have not been tried on a real Mac yet.

**Change or delete it**

Highlight an item and press **⌘E** to edit it or **⌘⌫** to delete it. **⌘Z** brings a deleted item back while the list is open.

## Is it safe for passwords?

Tuck can keep an item **private**, which suits passwords you paste a lot, such as ones for test accounts. For important ones, like your bank or email, use a password manager. It can check that you are on the right website, and Tuck cannot.

What Tuck does:

- Locks the content of private items with a key from your Mac's security chip, and never syncs it. A copy of the file can't be opened on another Mac.
- Shows private items as dots.
- Can ask for Touch ID, or your Mac password, before it pastes, copies or shows one. Turn on **Ask before using private items** in Settings.
- Marks a private item it puts on the clipboard, so that clipboard history apps know to skip it. It is gone from the clipboard after a second with one-step pasting on, and after 90 seconds with it off.
- Has no accounts, no network code and no tracking, and does not watch what you copy.

What to know:

- Turn on **Keep this private** when you save a password. Tuck turns it on by itself when the name sounds like a password, key or PIN, but it cannot always tell.
- While a private item is on the clipboard, other apps on your Mac can read it.
- Touch ID guards private items inside Tuck. A harmful app already running on your Mac could get around it and read them.
- If you move to a new Mac, private items have to be typed in again.
- Some older Intel Macs have no security chip (T2). There, Tuck uses your Keychain, and macOS asks for your Mac password after each update.
- Nobody outside the project has checked Tuck's security.

## Install

You need macOS 14 or later, on an Apple silicon or Intel Mac.

### Download it

1. Download [Tuck.dmg](https://github.com/maheenncodes/tuck/releases/latest/download/Tuck.dmg) and open it.
2. Drag Tuck to Applications.
3. Open Tuck from Applications. The first time, macOS says it could not verify Tuck. Click **Done**, not **Move to Bin** (or **Move to Trash**).
4. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. The button is there for about an hour. If it is gone, open Tuck again.

macOS shows this warning because Tuck is not registered with Apple, which costs $99 a year. If you would rather not skip it, build Tuck yourself instead.

### Or build it yourself

Run these in Terminal, in order.

1. Install Apple's command line tools, if you don't have them. You don't need Xcode.

   ```bash
   xcode-select --install
   ```

2. Download Tuck into your home folder.

   ```bash
   git clone https://github.com/maheenncodes/tuck.git ~/tuck
   ```

3. Build it and put it in Applications. The first time can take a few minutes.

   ```bash
   ~/tuck/scripts/install.sh
   ```

Tuck opens when this finishes.

Either way, look for its icon in the menu bar, near the Wi-Fi icon.

### Update

If you downloaded Tuck, quit it and follow the download steps again. If you built it, run this:

```bash
cd ~/tuck && git pull && ./scripts/install.sh
```

Your saved items stay. macOS treats each new version as a new app, so turn on one-step pasting again in Tuck's Settings.

## Where your data is

Everything is on your Mac, and only there.

- **Saved items:** `~/Library/Application Support/Tuck/saved-items.json`. Only your account can read it, and it never has the content of a private item.
- **Private items:** their content is locked in `private-items.json`, in the same folder.
- **Settings:** `~/Library/Preferences/io.github.maheenncodes.tuck.plist`.

## Licence

Tuck is open source under the [MIT licence](LICENSE).
