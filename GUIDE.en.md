# WinVimKR command reference

[한국어 사용 설명서](GUIDE.ko.md) · [English setup](README.en.md) · [Project home](README.md)

## Modes and global keys

WinVimKR starts in Insert mode. Capital letters in commands mean Shift plus the letter. Shortcuts apply across windows, including File Explorer, where `x` can delete a file. Return to Insert before switching away from a text editor.

| Key | Behavior |
| --- | --- |
| `Ctrl+[` | Enter Normal, cancel a pending command or leave a selection, search, overwrite or block insert |
| `Esc` | Pass through to the app |
| Left click | Return to Insert and let the app handle the click, drag or modifier combination |
| `CapsLock` | Cycle the badge in Normal. Elsewhere it toggles capitalization |
| `Shift+Space` | Tap for less than 0.4 seconds to toggle Korean input on release. Hold to hide the badge temporarily without changing the language |
| Physical Hangul key | Toggle Korean input on supported keyboards |
| `Alt+=` | Block the physical key combination that can switch to full-width input |

Normal blocks unassigned printable keys, Space, Tab and Enter. Most Ctrl and Alt combinations still reach the app. `Ctrl+Alt+V` passes through. To disable an optional command, change its entry in the `keys` map at the top of `VimMode.ahk` to `false`, then restart the script.

## Movement and scrolling

| Normal keys | Action |
| --- | --- |
| `h j k l` | Left, down, up, right |
| `w` / `b` | Next word start / current or previous word start |
| `e` | Just past the end of the current or next word |
| `0` / `^` / `$` | Line start / first nonblank / line end |
| `gg` / `G` | Document start / document end |
| `10G` | Jump to line 10. Replace 10 with another line number |
| `%` | Jump to a matching bracket |
| `Ctrl+F` / `Ctrl+B` | Page down / up. The caret may also move |
| `Ctrl+E` / `Ctrl+Y` | Scroll down / up one line where supported |
| `zz` | Center the current line |
| `H` / `M` / `L` | Move to the top, middle or bottom visible line |

**Counts and timing.** Numbers only specify a destination for `G`. A sequence like `3dd` may delete one line. Use the number row or a keypad with Num Lock enabled, then press Shift+G. The timeout between keys is 2 seconds for numbered jumps and indentation, and 0.8 seconds for `gg dd yy zz dw d$ yw ye y$`. The last key executes the command immediately. Adjust `motionTimeout` and `pairTimeout` in milliseconds in `VimMode.ahk`.

**Editor differences.** Scintilla and standard Windows Edit controls support direct line jumps and viewport commands. Folding and wrapping may change the result. VS Code uses its Go to Line dialog and does not support WinVimKR’s `zz H M L`. Other apps approximate jumps with Ctrl+Home and Down, up to line 500. Line scrolling uses native messages in Scintilla, Edit and RichEdit, and wheel events elsewhere.

Word boundaries depend on the editor. General controls often use Ctrl+Arrow, so punctuation and underscores may behave differently from Vim. Scintilla and Edit calculate word ends directly. In other apps `e` may land at the same point as `w`.

## Insert, edit and search

| Normal keys | Action |
| --- | --- |
| `i` | Insert at the caret. Lowercase `a` is disabled by default |
| `I` / `A` | Insert at Home / End |
| `o` / `O` | Open a line below / above and enter Insert |
| `x` | Send Delete |
| `dw` | Cut up to the start of the next word |
| `D` / `d$` | Cut through the end of the line |
| `dd` / `yy` | Cut / copy a line |
| `yw` / `ye` / `y$` | Copy up to the next word, through the word end or through the line end |
| `p` / `P` | Paste a line below / above, or paste character text at the Windows caret |
| `r` then a character | Replace one character and return to Normal |
| `R` | Start overwrite in Scintilla or VS Code. Exit with `Ctrl+[` |
| `J` | Join the next line |
| `>>` / `<<` | Indent / outdent one level |
| `u` / `Ctrl+R` | Send Ctrl+Z / Ctrl+Y to the app |
| `/` | Open Find. Enter submits and `Ctrl+[` cancels |
| `n` / `N` / `*` | Next match / previous match / find the current word or selection |

- **Clipboard.** Copy and cut commands replace the Windows clipboard. Linewise paste depends on the clipboard remaining unchanged. Opening lines and pasting can temporarily change clipboard contents before restoring them. Both values may appear in clipboard history.
- **Lines.** In VS Code and Notepad++, use one caret for linewise editing. Wrapped lines are treated as document lines there. Other inputs, including ProseMirror text fields, may use visual lines. Home behavior affects `O`. Opening lines does not add automatic indentation and may fail in single-line or paste-restricted fields.
- **Words.** `yw` includes trailing space up to the next word. `ye` may include the first word of the next line in VS Code. Notepad++ limits it to the current line. Some controls use clipboard inspection to avoid cutting across a newline. The selection or clipboard may still change.
- **Replace.** `r` waits up to 8 seconds. Composed Korean syllables may not work reliably. Start VS Code overwrite from its normal insertion state and exit before switching windows.
- **Join and brackets.** Use `J`, `%` and indentation in Scintilla, Edit or the VS Code editor. VS Code joins using End, Delete and Space, so indentation may remain or a space may be added on the last line. Bracket matching uses the editor command in VS Code. Scintilla and Edit scan the current line for a bracket.
- **Search and redo.** Search uses Ctrl+F, F3, Shift+F3 and Ctrl+F3. Matching options and shortcut availability depend on the app. Redo requires an app that uses Ctrl+Y. Pressing Ctrl+Y directly in Normal scrolls up.

## Selections

| Mode | Enter from Normal | Adjust the selection |
| --- | --- | --- |
| Visual | `v` | Start with one character. Use `h j k l`, `0`, `$`, `w` or `b` |
| Visual Line | `Shift+V` | Use `j` or `k` to extend by line. Repeat `>>` or `<<` while keeping the selection |
| Visual Block | `Ctrl+V` | Start at zero width. Extend with `h j k l`. Block `0` and `$` require Scintilla |

Press the starting shortcut again or use `Ctrl+[` to cancel. In Insert, `Ctrl+V` pastes normally.

- `y` copies, `d` and `x` cut, and `~` toggles letter case. These return to Normal. Block case conversion works in Notepad++ and VS Code.
- `c` changes the selection and enters Insert. For lines it leaves one empty line. For a block it starts at one position. Use `Shift+I` for simultaneous insertion.
- A zero-width block ignores `y d x c ~`. Tabs and wide characters follow the editor’s column calculations.
- **Examples.** `v l l y` copies three characters in Scintilla. `Shift+V j j >>` indents three lines. `Shift+V j Ctrl+C Ctrl+[` uses the app’s own copy command. In generic controls, wrapping, indentation and selection direction can change the range or leave a blank line.
- **Block example.** In Notepad++ or VS Code, press `Ctrl+V`, release Ctrl, then press `l j j y` to copy one column across three lines.

### Insert the same text on multiple lines

1. In Normal, press `Ctrl+V` at the target column. Use `j` or `k` to span lines and `h` or `l` to adjust width.
2. Press `Shift+I` to place carets at the left edge without deleting the selected text. Short lines receive text at their ends without extra padding.
3. Type the text. For example, `Ctrl+V j j Shift+I` followed by `//` prefixes three lines when started in column one.
4. Press `Ctrl+[` before changing tabs to leave a single caret on the first line. Scintilla’s temporary multi-edit settings are restored on exit.

### VS Code setup

Back up your keyboard shortcuts, open **Preferences: Open Keyboard Shortcuts (JSON)** and merge all 12 objects from [the example array](VSCode/keybindings.example.json). Preserve your existing entries. All function keys below use **Ctrl+Alt+Shift**.

| Function keys | Purpose |
| --- | --- |
| F1 / F12 | Select to the next word start / word end |
| F2 / F3 | Paste a line above / below |
| F4 / F5 | Copy / cut a line |
| F6 | Reduce a rightward column selection |
| F7 / F8 / F9 | Previous word start / word end / next word start |
| F10 / F11 | Copy a nonempty selection / collapse it to the left edge |

Block selection also uses Ctrl+Alt+Shift+Arrow. Check conflicting bindings and column selection settings. Switch to Insert before entering a terminal, search field or chat panel. Confirm the selection before cutting because VS Code may cut a whole line when nothing is selected.

## Language and display settings

WinVimKR starts with the first input state it can read. It tries to carry your Korean or English choice across apps and retries when an app overrides it. Some keyboard layouts and apps restrict IME control. Changing Vim modes preserves the language. If you release Space first, Shift remains available for the next keystroke.

Normal-mode CapsLock cycles through always visible, auto-hide and always hidden. The choice is saved in `VimMode.ini`. Auto-hide reacts to text, Space, Enter, Backspace and Delete. The badge returns after 0.8 seconds of inactivity. Moving the pointer within 8 pixels of the badge temporarily hides it.

| Indicator | Meaning |
| --- | --- |
| 한 with red underline | Korean input in Insert |
| Aa with light blue underline | English input in Insert |
| X with orange underline | Normal |
| Orange underline and a brief mode label | Other Vim modes, including Visual |

The underline starts at the bottom of the caret. Use **Vim 커서 표시** to toggle it or **Vim 커서 얇게 (높이 2px)** for a thinner line. Restarting restores the visible 3-pixel underline. Its width is 7, 9, 11, 13 or 15 pixels at 100%, 125%, 150%, 175% or 200% scaling, respectively.

The badge uses native PNGs at 100% (22×17), 125% (28×21) and 150% (33×25). Other scales and missing or mismatched images use a drawn fallback. Restart after replacing images.

### When the badge disappears

WinVimKR hides indicators when it cannot verify the caret. In Insert it also waits until the input language is known. It uses Windows caret coordinates, MSAA and UI Automation, with editor-specific handling for Scintilla and VS Code. In VS Code it tries to follow the active end of a selection and hides the badge when the direction is uncertain.

In Edge and Chrome, clicking noneditable content should leave the indicators hidden. In Google Sheets, enter cell editing mode to see them. Selecting a cell alone does not create a text caret.
