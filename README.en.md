# WinVimKR

[한국어](README.md) · **English** · [Command reference](GUIDE.en.md)

**Vim-style editing across Windows apps**

Use familiar Vi/Vim commands directly in Notepad, browser text fields and VS Code without opening Vim. Press `Ctrl+[` to enter Normal mode, even while typing Korean. Copy a line with `yy`, paste it below with `p`, or cut a line with `dd`. WinVimKR runs system-wide through AutoHotkey v2. Block selection and overwrite require a supported editor.

[Download ZIP](https://github.com/popomany/WinVimKR/releases/latest/download/WinVimKR.zip) · [Releases](https://github.com/popomany/WinVimKR/releases)

## See it in action

### Show or hide the mode badge

![The badge switches from Korean to English to Vi Normal mode, disappears during typing, returns after a pause, then turns off and back on.](assets/badge-vi-en.gif)

The badge beside the caret shows **한** for Korean input, **Aa** for English and **X** for Normal mode. Press `CapsLock` in Normal mode to cycle through **Always show → Auto-hide → Always hide**. Auto-hide brings the badge back 0.8 seconds after you stop typing.

### Keep just the underline

![The underline changes from red to light blue to orange in Vi Normal mode, then moves left with h and right with l while the badge stays hidden.](assets/cursor-vi-en.gif)

With the badge hidden, the underline still shows your input state. It turns **red** for Korean, **light blue** for English and **orange** for Normal and other command modes. To hide it too, right-click the AutoHotkey tray icon and uncheck **Vim 커서 표시** (Show Vim cursor).

## Install and run

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on 64-bit Windows.
2. [Download the project ZIP](https://github.com/popomany/WinVimKR/releases/latest/download/WinVimKR.zip) and extract the entire folder somewhere you can write files.
3. Exit any other copy of VimMode or utility that intercepts `Shift+Space`.
4. Double-click **VimMode.ahk**. Two processes start automatically. One handles keyboard input and the other manages the indicators and input language.
5. Try it in a scratch document with a few lines of text. Press `Ctrl+[`, use `h j k l` to move, then press `i` to resume typing.

> **Modes persist across windows.** In Normal mode, `x` sends Delete even in File Explorer. Press `i` before leaving your editor. To stop WinVimKR, right-click the AutoHotkey tray icon and select **Exit**.

## Common Vim commands

| Shortcut | Action |
| --- | --- |
| `Ctrl+[` | Enter Normal mode or cancel a selection |
| `i` or left click | Return to Insert mode |
| Physical Hangul key | Use the keyboard’s native Korean/English toggle |
| `Shift+Space` | Tap to switch between Korean and English |
| `CapsLock` | Cycle badge visibility in Normal mode |
| `w` · `b` · `e` | Move by word |
| `v` · `Shift+V` · `Ctrl+V` | Select characters, lines or a rectangular block |
| `yy` · `dd` · `p` | Copy, cut or paste a line |
| `/` · `n` · `N` | Find, next match or previous match |
| `u` · `Ctrl+R` | Undo or redo using the app’s shortcuts |

## Setup and compatibility

- **VS Code** users should back up their keyboard shortcuts and merge the 12 entries in [keybindings.example.json](VSCode/keybindings.example.json) into the existing array. Check for conflicts.
- **Block selection and overwrite** work in the VS Code editor and Scintilla-based editors such as Notepad++. Word boundaries and search behavior depend on the app.
- **Korean input** stays synchronized across supported windows. WinVimKR blocks `Alt+=` to prevent accidental full-width input. `Esc` goes to the active app.
- **Indicators** depend on the app exposing a usable caret position. They may disappear or lag when position or language information is unavailable.
- **Local data** includes the badge preference and full-width recovery diagnostics in `VimMode.ini`. Some editing commands overwrite the Windows clipboard.
- **Optional startup** works by placing a shortcut to `VimMode.ahk` in the Windows Startup folder.

See the [command reference](GUIDE.en.md) for selection examples, timing, limitations and app-specific behavior.

## License

Copyright (c) 2027 [Finnegan Jo](https://github.com/popomany)

The source code, documentation, keybinding examples, and PNG assets in this repository are distributed under the [MIT License](LICENSE). AutoHotkey is installed separately under its own license.
