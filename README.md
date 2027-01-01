# WinVimKR

**한글을 입력하다가도 `Ctrl+[`로 Vim 이동 키를 쓸 수 있는 Windows용 AutoHotkey v2 스크립트입니다.**

Vim-style navigation and editing on Windows, with Korean IME support and a caret-side mode indicator.

| 한글 입력 | 영문 입력 | Normal |
| :---: | :---: | :---: |
| ![한](Korean-150.png) | ![Aa](English-150.png) | ![X](Normal-150.png) |

## 1분 사용법

1. Windows 64비트 PC에 [AutoHotkey v2](https://www.autohotkey.com/)를 설치합니다.
2. 저장소 전체를 내려받아 쓰기 가능한 폴더에 압축을 풉니다.
3. 기존 VimMode 스크립트나 Shift+Space를 가로채는 다른 프로그램이 있다면 먼저 종료합니다.
4. **VimMode.ahk**를 더블클릭합니다. 키 처리와 화면 표시를 담당하는 두 프로세스가 실행됩니다.
5. 메모장의 빈 문서에 두 줄을 입력한 뒤 `Ctrl+[`를 누릅니다. `h`, `j`, `k`, `l`로 이동하고 `i`로 입력을 재개합니다.

> Windows 전역 단축키가 바뀝니다. 처음에는 저장하지 않아도 되는 문서에서 시험하세요. 종료하려면 작업 표시줄 알림 영역의 AutoHotkey 아이콘을 우클릭하고 **Exit**를 선택하세요.

## 자주 쓰는 키

| 키 | 동작 |
| --- | --- |
| `Ctrl+[` | Normal 진입 또는 선택 취소 |
| `i` 또는 마우스 왼쪽 클릭 | Insert로 복귀 |
| `Shift+Space` | 짧게 눌러 한영 전환 |
| `CapsLock` | Normal에서 모드 표시 방식을 순환 |
| `v` · `Shift+V` · `Ctrl+V` | Normal에서 문자·줄·블록 선택 |
| `yy` · `dd` · `p` | 줄 복사·삭제·붙여넣기 |
| `u` · `Ctrl+R` | 앱의 실행 취소·다시 실행 |

`Esc`는 앱으로 전달됩니다. 한영 상태는 앱을 전환해도 유지하도록 동기화하며, 전각 전환을 방지하기 위해 `Alt+=`를 차단합니다.

## 호환성과 설정

- **VS Code**에서는 [단축키 예제](VSCode/keybindings.example.json)의 12개 항목을 기존 키보드 바로 가기 JSON 배열에 병합하세요. 기존 설정을 백업하고 충돌하는 키를 확인하세요.
- **블록 선택과 덮어쓰기**는 VS Code와 Scintilla 기반 편집기에서 지원합니다. 일반 앱의 단어 이동과 찾기는 해당 앱의 단축키에 따라 달라집니다.
- 표시 위치는 앱이 제공하는 접근성 정보에 따라 달라집니다. 표시가 지연되거나 보이지 않는 경우 입력 모드를 먼저 확인하세요.
- 일부 편집 명령은 시스템 클립보드를 사용합니다. 표시 설정과 전각 복구 진단 값은 같은 폴더의 `VimMode.ini`에 기록됩니다.
- 자동 시작은 선택 사항입니다. Windows 시작프로그램 폴더에 `VimMode.ahk`의 바로가기를 추가하세요. 표시 프로세스는 자동으로 시작됩니다.

전체 키 목록과 앱별 제약은 [한국어 사용 설명서](GUIDE.ko.md)에서 확인하세요.

## English quick start

Install AutoHotkey v2 on 64-bit Windows, extract the entire project into a writable directory, and run **VimMode.ahk**. Try it in an empty document first. Press `Ctrl+[` for Normal mode, use `h j k l` to move, then press `i` to type. The script handles global shortcuts, including Shift+Space for Korean input. Exit from the AutoHotkey tray menu.

## License

Copyright (c) 2027 [Finnegan Jo](https://github.com/popomany)

WinVimKR의 소스 코드, 문서, 단축키 예제와 PNG 이미지에는 [MIT 라이선스](LICENSE)가 적용됩니다. 별도로 설치하는 AutoHotkey에는 자체 라이선스가 적용됩니다.

The source code, documentation, keybinding examples, and PNG assets in this repository are distributed under the [MIT License](LICENSE). AutoHotkey is installed separately under its own license.
