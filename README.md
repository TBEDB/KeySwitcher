# KeySwitcher for macOS

> 🇰🇷 **한국어 사용자이신가요? → [한국어 README 보기](README.ko.md)**

English | [한국어](README.ko.md)

![macOS](https://img.shields.io/badge/macOS-13.0%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

![KeySwitcher demo — the menu bar icon flips between 🍎 and a Windows-style grid as you click between a Mac app and a remote window](docs/keyswitcher-demo.gif)

🍎 **A menu bar app for Mac users** — when you use a Windows remote desktop or a
virtual machine on your Mac, your keyboard layout switches automatically the moment
you click the window.

Traditional remapping tools make you pick a profile by hand every time you move
between your Mac and a remote session. KeySwitcher takes that chore away: it
**detects the app you're working in** — remote desktop or VM — and applies the
keyboard layout you want, automatically.

Click into a Windows remote/VM app (Windows App, VMware Fusion, Parallels Desktop) and
**command ↔ option are swapped automatically**; click back into a Mac app and your
original Mac layout is restored. No more fiddling with settings every time you enter
a remote session.

- **100% native**: pure Swift + built-in macOS APIs only
- **No drivers**: no kernel extensions, no virtual keyboard drivers
- **No permissions**: does not ask for Accessibility or Input Monitoring
- **Built-in language profiles**: Korean (한/영 key), Japanese (英数/かな), and US
  layouts, switchable in one click
- **Multilingual UI**: Korean, Japanese, and English — follows your system language
  (changeable in Settings)

## Who is this for?

- **Mac users working over remote desktop / VDI** — connecting to a corporate Windows
  box via Windows App (RDP), Citrix, or other remote tools. Especially solves the IME
  toggle-key problem on Korean/Japanese Windows
- **Developers running VMs in Parallels · VMware · UTM** — Windows/Linux shortcuts
  inside the VM window, Mac shortcuts outside, switched just by clicking
- **CrossOver/Wine users** — add the app's bundle ID and the same swap applies
- **Game streaming (Moonlight, Steam Link, …)** — keep the remote gaming PC's
  Alt/Ctrl positions under your fingers
- **Mac users with Windows-layout mechanical keyboards** — independent of remoting,
  a per-device rule can keep "always swap ⌘↔⌥ on this keyboard only"

## Language profiles

Switch in one click from the menu bar → **"Windows Profile"**
(also available in Settings → "Key Mappings" tab → "Load Language Preset"):

| Profile | Mappings | Notes |
|---|---|---|
| Korean Windows | swap `⌘↔⌥`, `right ⌘ → right ⌥` | On Korean Windows, right Alt = **Hangul/English**, right Ctrl = Hanja |
| Japanese Windows (JIS) | swap `⌘↔⌥`, `英数→無変換`, `かな→変換` | Use the 英数/かな keys of a Mac JIS keyboard to drive Windows MS-IME. Assign IME off/on to 無変換/変換 in Windows 11 IME settings for a Mac-like feel |
| Standard (US/Global) | swap `⌘↔⌥` only | For layouts that need no IME keys |

Feel free to edit individual mappings after loading a preset — presets are just
starting points.

## How it works

- Detects the frontmost app changing (= your click) via
  `NSWorkspace.didActivateApplicationNotification`. No special permissions needed.
- Remapping is applied at the system level with macOS's built-in `hidutil`
  (IOHIDFamily `UserKeyMapping`), so it takes effect instantly for every app and
  every input.
- Global mappings are applied first, then per-device (VendorID/ProductID) mappings
  override them.

## Build & run

```bash
./build.sh
open build/KeySwitcher.app
```

A 🍎 (Mac mode) / 田 (Windows mode) icon appears in the menu bar.

### Launch at login

System Settings → General → Login Items → add `KeySwitcher.app`.

## ⚠️ Using alongside other key-remapping tools

Remapping tools that grab keyboard devices exclusively through a virtual driver can
prevent this app's system remappings from applying, or cause them to apply twice.
If you use such a tool, disable its device modification (or quit it) while using
KeySwitcher.

## Settings

Everything is editable in a GUI via **menu bar → "Settings…"** (no rebuild needed):

- **Target Apps**: the list of apps that trigger Windows mode. Pick from running
  apps, choose an app in /Applications, or type a bundle ID.
  Defaults: Windows App, VMware Fusion, Parallels Desktop
- **Key Mappings**: from → to mappings applied to all keyboards in Windows mode
  (keys picked from dropdowns)
- **Device Rules**: Mac/Windows-mode mappings for specific keyboards (VID/PID).
  "Add from Connected Keyboards" fills in the IDs automatically.
- **General**: UI language (Follow System / 한국어 / 日本語 / English) and menu bar
  icons (SF Symbol names or emoji)

Click "Save & Apply" and changes take effect immediately.

Settings are stored in `~/Library/Application Support/KeySwitcher/config.json`;
you can also edit the file directly and use menu bar → "Reload Config".

### Default target apps (bundle IDs)

| App | Bundle ID |
|---|---|
| Windows App (formerly Microsoft Remote Desktop) | `com.microsoft.rdc.macos` |
| VMware Fusion | `com.vmware.fusion` |
| Parallels Desktop | `com.parallels.desktop.console` |

To add another remote/VM app, pick it from running apps in the "Target Apps" tab,
or find its bundle ID with:

```bash
mdls -name kMDItemCFBundleIdentifier "/Applications/AppName.app"
```

### Using on another Mac

Just copy `build/KeySwitcher.app`. It is ad-hoc signed, so if Gatekeeper blocks the
first launch, right-click → Open. Settings are created per Mac, so re-add device
rules (VID/PID) there via "Add from Connected Keyboards".

### Config file format

```jsonc
{
  "language": "en",                  // UI language ("ko"/"ja"/"en"; omit to follow system)
  "macIcon": "🍎",                   // menu bar icon — SF Symbol name or emoji/text
  "windowsIcon": "square.grid.2x2.fill",
  "pausedIcon": "⏸",
  "windowsApps": [ ... ],            // Windows mode when one of these is frontmost
  "windowsGlobalMappings": [ ... ],  // applied to all keyboards in Windows mode
  "deviceRules": [                   // per-device mappings (override global)
    {
      "vendorID": 1234, "productID": 5678,
      "macMappings": [ ... ],        // applied to this device in Mac mode
      "windowsMappings": [ ... ]     // applied to this device in Windows mode
    }
  ]
}
```

- Icons: an SF Symbol name renders in the same monochrome style as system menu bar
  icons. Windows-mode candidates: `square.grid.2x2.fill` (Windows-logo-like, default),
  `pc`, `desktopcomputer`, `display`, `macwindow`. Mac-mode candidates: `applelogo`,
  or any emoji (🍎, 💻, 🖥️, …). Browse all symbols in Apple's "SF Symbols" app.
- Find an app's bundle ID: `mdls -name kMDItemCFBundleIdentifier /Applications/AppName.app`
- Find keyboard VendorID/ProductID: `hidutil list`
- Available key names: `left_command`, `left_option`, `left_control`, `left_shift`,
  `right_command`, `right_option`, `right_control`, `right_shift`, `caps_lock`,
  `escape`, `tab`, `grave_accent_and_tilde`, `insert`, `home`, `end`, `page_up`,
  `page_down`, `delete_forward`, `lang1` (Hangul/English · かな), `lang2` (英数),
  `international2` (カタカナ/ひらがな), `international4` (変換),
  `international5` (無変換) — to add more, put the HID usage code into the
  `hidUsages` table in `Sources/main.swift`.

The defaults include only the global Windows-mode swap (`L⌘↔L⌥`, `R⌘→R⌥`) and no
device rules. Add device rules in Settings if a specific keyboard needs different
mappings.

## Manual reset if remappings are left behind

Remappings are removed automatically on normal quit (signal handlers included), but a
force kill (kill -9) or crash can leave them in place. In that case:

```bash
# clear global mappings
hidutil property --set '{"UserKeyMapping":[]}'
# if you used device rules, clear those devices too (use your own VID/PID)
hidutil property --matching '{"VendorID":<VID>,"ProductID":<PID>}' --set '{"UserKeyMapping":[]}'
```

(A reboot also clears everything.)

## Security & privacy

- **It does not read your keystrokes.** No event taps, no Input Monitoring API, and
  no Accessibility permission. All it does is hand a key-substitution table to
  macOS's built-in `hidutil`; the OS performs the substitution.
- **No network access.** Nothing is ever sent anywhere.
- No admin rights required; settings live only in
  `~/Library/Application Support/KeySwitcher/`.

## Limitations & future work

- Browser-based remoting (e.g. Chrome Remote Desktop) cannot be distinguished from
  the rest of the browser. (Reading tab/window titles would require Accessibility
  permission — future work.)
- `hidutil` remapping is simple 1:1 key substitution only. Complex rules such as
  modifier-conditional mappings would require a CGEventTap approach (which needs the
  Input Monitoring permission).
