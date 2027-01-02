# WinVimKR

**한국어 · English** · [English only](README.en.md) · [한국어 사용 설명서](GUIDE.ko.md) · [English command reference](GUIDE.en.md)

**Windows 앱에서 Vi/Vim 명령으로 텍스트 편집하기**

Vim을 따로 실행하지 않고 메모장, 브라우저 입력창, VS Code에서 익숙한 Vi/Vim 명령을 사용하세요. 한글을 입력하다가도 `Ctrl+[`로 Normal 모드에 들어가 `yy`로 한 줄을 복사하고 `p`로 아래에 붙여넣거나 `dd`로 한 줄을 잘라낼 수 있습니다. 이동·선택·편집·검색 명령은 Windows 전역에서 사용할 수 있으며, 블록 선택과 덮어쓰기는 지원되는 편집기에서만 동작합니다.

**Vim-style editing across Windows apps**

Use familiar Vi/Vim commands directly in Notepad, browser text fields and VS Code without opening Vim. Press `Ctrl+[` to enter Normal mode, even while typing Korean. Copy a line with `yy`, paste it below with `p`, or cut a line with `dd`. WinVimKR runs system-wide through AutoHotkey v2. Block selection and overwrite require a supported editor.

[다운로드 · Download ZIP](https://github.com/popomany/WinVimKR/releases/latest/download/WinVimKR.zip) · [릴리스 · Releases](https://github.com/popomany/WinVimKR/releases)

## 실제 동작 · Demo

### 모드 표시와 숨김 설정 · Mode badge

![The badge switches from Korean to English to Vi Normal mode, disappears during typing, returns after a pause, then turns off and back on.](assets/badge-vi-en.gif)

Normal에서 `CapsLock`을 누르면 **항상 보임 → 자동 숨김 → 항상 숨김** 순으로 바뀝니다. 자동 숨김에서는 입력을 멈추면 0.8초 뒤에 표시가 돌아옵니다.

The badge beside the caret shows **한** for Korean input, **Aa** for English and **X** for Normal mode. Press `CapsLock` in Normal mode to cycle through **Always show → Auto-hide → Always hide**. Auto-hide brings the badge back 0.8 seconds after you stop typing.

### 가로커서만 사용하기 · Underline only

![The underline changes from red to light blue to orange in Vi Normal mode, then moves left with h and right with l while the badge stays hidden.](assets/cursor-vi-en.gif)

모드 표시를 숨겨도 가로커서는 남습니다. 한글은 **빨간색**, 영문은 **하늘색**, Normal은 **주황색**입니다. 가로커서도 숨기려면 트레이 메뉴에서 **Vim 커서 표시**를 끄세요.

With the badge hidden, the underline still shows your input state. It turns **red** for Korean, **light blue** for English and **orange** for Normal and other command modes. To hide it too, right-click the AutoHotkey tray icon and uncheck **Vim 커서 표시** (Show Vim cursor).

## 설치와 실행 · Install and run

1. Windows 64비트 PC에 [AutoHotkey v2](https://www.autohotkey.com/)를 설치합니다.
2. [프로젝트 ZIP](https://github.com/popomany/WinVimKR/releases/latest/download/WinVimKR.zip)을 내려받아 쓰기 가능한 폴더에 압축을 풉니다.
3. 기존 VimMode 스크립트나 Shift+Space를 가로채는 다른 프로그램이 있다면 먼저 종료합니다.
4. **VimMode.ahk**를 더블클릭합니다. 키 처리와 화면 표시를 담당하는 두 프로세스가 실행됩니다.
5. 메모장의 빈 문서에 두 줄을 입력한 뒤 `Ctrl+[`를 누릅니다. `h`, `j`, `k`, `l`로 이동하고 `i`로 입력을 재개합니다.

> **모드는 창을 바꿔도 유지됩니다.** Normal에서 `x`는 파일 탐색기에서도 Delete로 동작하므로 편집기를 떠나기 전에 `i`로 Insert에 복귀하세요. 처음에는 저장하지 않아도 되는 문서에서 시험하세요. 종료하려면 작업 표시줄 알림 영역의 AutoHotkey 아이콘을 우클릭하고 **Exit**를 선택하세요.

### English setup

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on 64-bit Windows.
2. [Download the project ZIP](https://github.com/popomany/WinVimKR/releases/latest/download/WinVimKR.zip) and extract the entire folder somewhere you can write files.
3. Exit any other copy of VimMode or utility that intercepts `Shift+Space`.
4. Double-click **VimMode.ahk**. Two processes start automatically. One handles keyboard input and the other manages the indicators and input language.
5. Try it in a scratch document with a few lines of text. Press `Ctrl+[`, use `h j k l` to move, then press `i` to resume typing.

> **Modes persist across windows.** In Normal mode, `x` sends Delete even in File Explorer. Press `i` before leaving your editor. To stop WinVimKR, right-click the AutoHotkey tray icon and select **Exit**.

## 자주 쓰는 Vim 명령 · Common Vim commands

| 키 · Key | 동작 | Action |
| --- | --- | --- |
| `Ctrl+[` | Normal 진입 또는 선택 취소 | Enter Normal mode or cancel a selection |
| `i` 또는 마우스 왼쪽 클릭 | Insert로 복귀 | Return to Insert mode with `i` or a left click |
| 한영 키 · Hangul key | Windows의 한영 전환 기능 그대로 사용 | Use the keyboard’s native Korean/English toggle |
| `Shift+Space` | 짧게 눌러 한영 전환 | Tap to switch between Korean and English |
| `CapsLock` | Normal에서 모드 표시 방식을 순환 | Cycle badge visibility in Normal mode |
| `v` · `Shift+V` · `Ctrl+V` | Normal에서 문자·줄·블록 선택 | Select characters, lines or a rectangular block |
| `w` · `b` · `e` | 단어 단위로 이동 | Move by word |
| `/` · `n` · `N` | 찾기·다음 결과·이전 결과 | Find, next match or previous match |
| `yy` · `dd` · `p` | 줄 복사·삭제·붙여넣기 | Copy, cut or paste a line |
| `u` · `Ctrl+R` | 앱의 실행 취소·다시 실행 | Undo or redo using the app’s shortcuts |

`Esc`는 앱으로 전달됩니다. 한영 상태는 앱을 전환해도 유지하도록 동기화하며, 전각 전환을 방지하기 위해 `Alt+=`를 차단합니다.

`Esc` goes to the app. WinVimKR synchronizes Korean input across supported apps and blocks `Alt+=` to prevent accidental full-width input.

## 호환성과 설정 · Compatibility and settings

- **VS Code**에서는 [단축키 예제](VSCode/keybindings.example.json)의 12개 항목을 기존 키보드 바로 가기 JSON 배열에 병합하세요. 기존 설정을 백업하고 충돌하는 키를 확인하세요.
- **블록 선택과 덮어쓰기**는 VS Code와 Scintilla 기반 편집기에서 지원합니다. 일반 앱의 단어 이동과 찾기는 해당 앱의 단축키에 따라 달라집니다.
- 표시 위치는 앱이 제공하는 접근성 정보에 따라 달라집니다. 표시가 지연되거나 보이지 않는 경우 입력 모드를 먼저 확인하세요.
- 일부 편집 명령은 시스템 클립보드를 사용합니다. 표시 설정과 전각 복구 진단 값은 같은 폴더의 `VimMode.ini`에 기록됩니다.
- 자동 시작은 선택 사항입니다. Windows 시작프로그램 폴더에 `VimMode.ahk`의 바로가기를 추가하세요. 표시 프로세스는 자동으로 시작됩니다.

전체 키 목록과 앱별 제약은 [한국어 사용 설명서](GUIDE.ko.md)에서 확인하세요.

- **VS Code** users should back up their keyboard shortcuts and merge the 12 entries in [keybindings.example.json](VSCode/keybindings.example.json) into the existing array. Check for conflicts.
- **Block selection and overwrite** work in the VS Code editor and Scintilla-based editors such as Notepad++. Word boundaries and search behavior depend on the app.
- **Korean input** stays synchronized across supported windows. WinVimKR blocks `Alt+=` to prevent accidental full-width input. `Esc` goes to the active app.
- **Indicators** depend on the app exposing a usable caret position. They may disappear or lag when position or language information is unavailable.
- **Local data** includes the badge preference and full-width recovery diagnostics in `VimMode.ini`. Some editing commands overwrite the Windows clipboard.
- **Optional startup** works by placing a shortcut to `VimMode.ahk` in the Windows Startup folder.

See the [command reference](GUIDE.en.md) for selection examples, timing, limitations and app-specific behavior.

## 라이선스 · License

Copyright (c) 2027 [Finnegan Jo](https://github.com/popomany)

WinVimKR의 소스 코드, 문서, 단축키 예제와 PNG 이미지에는 [MIT 라이선스](LICENSE)가 적용됩니다. 별도로 설치하는 AutoHotkey에는 자체 라이선스가 적용됩니다.

The source code, documentation, keybinding examples, and PNG assets in this repository are distributed under the [MIT License](LICENSE). AutoHotkey is installed separately under its own license.
