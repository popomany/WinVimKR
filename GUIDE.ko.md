# WinVimKR 사용 설명서

[설치와 실행](README.md) · [English command reference](GUIDE.en.md)

## 사용법

입력 커서 옆에 한글은 Korean, 영문은 English, NORMAL은 Normal 이미지를 표시한다. 화면 배율별 원본 PNG를 한 번씩 불러와 재사용한다.

| 배율 | 파일 이름 예시 | 크기 |
|---|---|---|
| 100% | Korean-100.png | 22×17px |
| 125% | Korean.png | 28×21px |
| 150% | Korean-150.png | 33×25px |

다른 배율이거나 파일을 읽을 수 없거나 크기가 다르면 해당 표시를 직접 그린다. 이때 NORMAL의 두 대각선은 테두리 안쪽 모서리를 잇는다. 파일을 교체한 뒤에는 스크립트를 다시 실행한다.

NORMAL에서 CapsLock을 한 번씩 누르면 다음 순서로 표시 방식이 바뀌며, 선택한 방식은 VimMode.ini에 저장된다.

1. 항상 보임 — 타이핑할 때도 커서 오른쪽 아래에 표시한다.
2. 자동 사라짐 — 문자, 공백, Enter, Backspace, Delete를 입력하는 동안 한영 표시를 숨기고 마지막 입력 0.8초 후 다시 표시한다.
3. 항상 안 보임 — 한영 이미지와 NORMAL 이미지를 모두 숨긴다. 가로선 설정은 유지된다.

항상 보임과 자동 사라짐에서는 마우스가 표시에서 8px 이내로 접근하면 잠시 숨긴다.

한글 표시는 1px 회색 테두리 안에 흰색 한을 표시한다. 배경은 위쪽이 태극기 빨강, 아래쪽이 태극기 파랑이며 파란 영역이 1px 더 높다. 영문은 1px 회색 테두리 안에 밝은 파란색 세로줄과 남색 바탕의 흰 Aa를 표시한다. NORMAL과 INSERT로 전환하면 가로선 색으로 구분한다. 그 외 모드의 이름은 한영 표시 오른쪽에 3px 간격을 두고 0.7초 동안만 나타난다. 오른쪽 공간이 부족하면 두 표시가 함께 왼쪽으로 이동하고, 아래 공간이 부족하면 커서 위로 이동한다. 입력 커서가 움직이면 Windows 접근성 이벤트를 받아 위치를 다시 확인한다. 일반 입력창에서는 Windows 기본 좌표, MSAA 커서 객체, UI Automation 순으로 확인한다. Scintilla 편집기는 전용 좌표를 사용한다. VS Code 본문에서 한 구간을 드래그하면 선택 범위 양끝의 좌표를 확인해 드래그를 마친 쪽에 표시한다. VS Code에서는 UI Automation을 우선 사용하고 일반 커서 위치를 얻지 못할 때만 MSAA로 보완한다. 키보드로 선택할 때는 선택 전 위치와 양끝을 비교하고, 방향을 확인할 수 없으면 표시를 숨긴다. 다른 창으로 전환하면 선택 기준을 초기화한다. Edge와 Chrome에서는 실제 커서 좌표를 얻지 못하면 편집 가능한 입력란에서만 텍스트 선택 위치를 대신 사용한다. 일반 본문이나 빈 영역을 클릭했을 때는 선택 위치에 가로선이나 한영 표시를 띄우지 않는다. Google 스프레드시트에서 셀을 선택만 하면 가로선과 한영 표시를 모두 숨긴다. 셀 편집을 시작하면 입력 커서에 맞춰 다시 표시한다. 위치를 확인할 수 없으면 한영 표시와 NORMAL 표시를 숨기고, 위치가 확인되면 다시 표시한다. 새 창에서 입력 상태를 읽지 못하면 확인될 때까지 한영 표시를 보류한다.

입력 위치에서 오른쪽으로 뻗는 가로선은 INSERT에서 한글이면 빨간색(#CD2E3A), 영문이면 하늘색(#40BFFF), NORMAL과 VISUAL 등 나머지 Vim 모드에서 주황색(#FF8800)으로 표시된다. 커서 위치를 확인하지 못하면 가로선을 숨긴다. INSERT에서는 한영 상태를 확인하지 못해도 가로선을 숨긴다. 트레이의 AutoHotkey 아이콘을 우클릭해 ‘Vim 커서 표시’를 켜거나 끌 수 있다. ‘Vim 커서 얇게 (높이 2px)’를 선택하면 높이가 2px로 줄어든다. 스크립트를 다시 실행하면 표시가 켜지고 높이가 3px로 돌아간다. 가로선 길이는 모니터 배율에 따라 100%에서 7px, 125%에서 9px, 150%에서 11px, 175%에서 13px, 200%에서 15px로 바뀐다.

VimMode.ahk는 vi - INSERT로 시작한다. Ctrl+[로 NORMAL에 들어가고 NORMAL에서 i를 누르면 INSERT로 돌아간다. 어느 모드에서든 마우스 왼쪽 버튼을 누르면 INSERT로 전환한다. 더블클릭, 드래그, Ctrl·Shift·Alt 조합 클릭은 앱이 그대로 처리한다. Ctrl+Alt+V는 가로채지 않는다.

| 상태 | 키 | 동작 |
| --- | --- | --- |
| NORMAL | CapsLock | 항상 보임 → 자동 사라짐 → 항상 안 보임 → 항상 보임 |
| NORMAL 외 | CapsLock | 대문자 고정 |
| 모든 모드 | Esc | 앱의 기본 동작 |
| 모든 모드 | 물리 한영 키 | 한글과 영문 전환 |
| NORMAL | i | 현재 위치에서 입력 시작 (소문자 a는 미할당) |
| NORMAL | o / O | 현재 줄 아래 / 위에 빈 줄을 만들고 INSERT 진입 |
| NORMAL | I / A | Home / End 위치에서 INSERT 진입 |
| NORMAL | gg / G | 문서 처음 / 끝으로 이동 (Ctrl+Home / Ctrl+End) |
| INSERT | Ctrl+[ | NORMAL로 복귀 |
| NORMAL | v | 한 글자 선택, VISUAL 진입 |
| NORMAL | Ctrl+V | 폭 0으로 VISUAL BLOCK 진입 (Scintilla, VS Code) |
| VISUAL / VISUAL BLOCK | h j k l, 0, $ | 방향 또는 줄 경계로 선택 범위 조절 |
| VISUAL BLOCK | I (Shift+I) | 선택한 각 줄의 왼쪽 경계에서 동시 입력 |
| BLOCK INSERT | Ctrl+[ | 동시 입력을 끝내고 NORMAL로 전환 |
| VISUAL / VISUAL LINE / VISUAL BLOCK | `~` (Shift + 백틱) | 선택한 글자의 대소문자를 반전하고 NORMAL로 복귀. 블록 반전은 Notepad++와 VS Code에서 지원. VS Code에서는 클립보드를 임시 사용 후 복원 |
| VISUAL | w / b | 단어 단위로 선택 범위 이동 |
| VISUAL / VISUAL BLOCK | y / d / x / c | 복사 / 잘라내기 / 잘라내기 / 잘라내고 입력 |
| NORMAL | Shift+V | 현재 줄 선택, VISUAL LINE 진입 |
| VISUAL LINE | j / k | 선택 끝을 아래 / 위로 한 줄 이동 |
| VISUAL LINE | >> / << | 선택한 줄 전체 들여쓰기 / 내어쓰기 후 선택 유지 |
| VISUAL LINE | y | 선택 줄 복사 후 NORMAL |
| VISUAL LINE | d / x | 선택 줄 잘라내기 후 NORMAL |
| VISUAL LINE | c | 선택 줄을 비우고 INSERT |
| VISUAL LINE | Ctrl+C | 앱의 복사 기능 사용 |
| VISUAL LINE | Ctrl+[ 또는 Shift+V | 선택 해제 후 NORMAL로 복귀 |
| NORMAL | h j k l | 왼쪽, 아래, 위, 오른쪽 |
| NORMAL | Ctrl+F / Ctrl+B | 한 화면 아래 / 위 (Page Down / Page Up) |
| NORMAL | Ctrl+E / Ctrl+Y | 한 줄 아래 / 위로 화면 스크롤 |
| NORMAL | w / b | 다음 단어 시작 / 현재 단어 시작 (이미 시작이면 이전 단어 시작) |
| NORMAL | 0 / ^ (Shift+6) / $ (Shift+4) | 줄 시작 / 들여쓰기 뒤 첫 글자 / 줄 끝 |
| NORMAL | x | Delete |
| NORMAL | dw | 커서부터 다음 단어 시작 전까지 잘라내기 |
| NORMAL | D (Shift+D) / d$ | 커서부터 현재 줄 끝까지 잘라내기 |
| NORMAL | dd / yy | 현재 줄 잘라내기 / 복사 |
| NORMAL | p | 줄 복사나 잘라내기 직후 클립보드가 그대로면 현재 줄 아래에 일반 텍스트로 붙여넣기. 다른 내용이면 Ctrl+V |
| NORMAL | e | 단어 마지막 글자 뒤로 이동 (이미 끝이면 다음 단어 끝) |
| NORMAL | P | 줄 단위로 복사했으면 현재 줄 위에, 그 외에는 커서 위치에 붙여넣기 |
| NORMAL | yw / ye / y$ | 다음 단어 앞까지 / 단어 끝까지 / 줄 끝까지 복사 |
| NORMAL | r 다음 한 글자 | 한 글자 교체 후 Normal 유지 |
| NORMAL | R | 덮어쓰기 시작. Ctrl+[로 종료 |
| NORMAL | J | 다음 줄을 현재 줄에 연결 |
| NORMAL | % | 대응하는 괄호로 이동 |
| NORMAL | zz | 현재 줄을 화면 중앙에 배치 |
| NORMAL | 숫자 뒤 G | 지정한 줄로 이동. 예를 들어 10G는 10번째 줄 |
| NORMAL | H / M / L | 보이는 화면 위 / 가운데 / 아래 줄로 이동 |
| NORMAL | >> / << | 현재 줄 한 단계 들여쓰기 / 내어쓰기 |
| NORMAL | / | 앱의 찾기 창 열기. 검색어 입력 후 Enter, 취소는 Ctrl+[ |
| NORMAL | n / N | 다음 / 이전 검색 결과 |
| NORMAL | * | 커서의 단어나 현재 선택을 다음 위치에서 검색 |
| NORMAL | u | 앱의 실행 취소(Ctrl+Z) |
| NORMAL | Ctrl+R | 취소한 작업 다시 실행(Ctrl+Y) |

숫자 뒤 G, >>, <<는 각 키 사이에 2초(motionTimeout)를 허용한다. gg, dd, yy, zz, dw, d$, yw, ye, y$는 0.8초(pairTimeout)다. 마지막 키를 누르면 바로 실행한다. 두 설정은 VimMode.ahk에서 밀리초로 지정한다. Ctrl+[로 대기 중인 명령을 취소할 수 있다.
모드 전환 시 잠깐 상태를 표시한다. 트레이 아이콘에 마우스를 올리면 현재 모드가 표시된다. 완전히 종료하려면 아이콘을 우클릭하고 Exit를 선택한다.
Normal에서 Ctrl+R은 앱에 Ctrl+Y를 보낸다. Ctrl+Y를 직접 누르면 기존처럼 한 줄 위로 스크롤한다. Ctrl+Y를 다시 실행으로 지원하지 않는 앱에서는 해당 앱의 단축키가 동작한다. Insert의 Ctrl+R은 앱으로 그대로 전달된다.

VimMode.ahk 상단 keys에서 사용하지 않을 키의 true를 false로 바꾸고 VimMode.ahk를 다시 실행한다.

## 사용 범위

- 모드는 창을 바꿔도 유지된다. NORMAL에서는 탐색기에서도 x가 Delete로 동작하므로 편집창을 떠나기 전에 i로 INSERT로 돌아간다.
- Esc는 앱에 그대로 전달된다. vi 명령 취소와 NORMAL 복귀에는 Ctrl+[를 사용한다.
- NORMAL에서는 등록하지 않은 일반 문자, 숫자, 기호, 공백, Tab, Enter를 차단한다. Ctrl이나 Alt를 조합한 앱 단축키는 대부분 그대로 동작한다.
- CapsLock과 Vim 모드 전환은 현재 한영 상태를 유지한다. Shift+Space를 0.4초 미만으로 누르면 키를 뗄 때 한영이 한 번 전환된다. 0.4초 이상 누르면 한영 전환 없이 한, Aa, X 표시만 숨긴다. 둘 중 한 키를 떼면 기존 표시 방식으로 돌아온다. 가로커서는 유지된다. Shift+Space로 전환한 뒤 Shift를 계속 누르면 이어지는 입력에도 Shift가 유지된다. 물리 한영 키가 있는 키보드에서는 해당 키로도 전환할 수 있다. 이모지 패널은 Win + .으로 연다. Alt와 = 키 조합은 전각 전환을 막기 위해 물리 키 위치 기준으로 누름과 뗌을 차단한다. 스크립트는 마지막으로 선택한 한영 상태를 기억한다. 창이나 입력란이 바뀌면 새 한국어 입력기에 그 상태를 적용하고, 앱이 나중에 상태를 다시 바꾸면 재시도한다. 한/Aa 표시는 실제로 읽은 상태를 따르며, 확인할 수 없으면 숨긴다. 실행 시에는 처음 확인한 입력 상태로 시작한다. 다른 언어의 키보드 배열과 입력기 제어를 제한하는 앱에서는 동기화되지 않을 수 있다.
- 줄 선택은 Home, Shift+End, Shift+오른쪽을 사용한다. 자동 줄바꿈, 들여쓰기, 마지막 줄에서는 앱에 따라 선택 범위가 달라지거나 빈 줄이 남을 수 있다. yy 뒤에는 선택 시작점으로 이동한다.
- dd, yy, dw, D, d$는 Windows 클립보드를 덮어쓴다. 줄 붙여넣기 중에는 줄바꿈을 앞에 붙인 텍스트로 잠시 바꾸고, 다른 복사가 없으면 원래 클립보드를 복원한다. 클립보드 기록에는 두 내용이 모두 남을 수 있다.


## 줄 입력과 이동

대문자는 Shift와 함께 누른다. o와 O는 클립보드에 줄바꿈을 잠시 넣어 붙여넣고, 다른 복사가 없으면 약 0.18초 후 원래 내용을 복원한다. 자동 들여쓰기는 구현하지 않았다. 한 줄 입력창이나 붙여넣기가 제한된 앱에서는 줄이 생기지 않을 수 있다. Home이 들여쓰기를 건너뛰는 편집기에서는 O의 위치도 달라질 수 있다. G는 문서 끝으로 이동하며 마지막 줄의 첫 글자로 이동하지 않는다.



## 화면 스크롤

네 단축키는 NORMAL에서만 사용한다. INSERT에서는 앱의 찾기, 굵게, 다시 실행 등이 그대로 동작한다. Ctrl+F와 Ctrl+B는 앱에 따라 커서도 이동한다. Ctrl+E와 Ctrl+Y는 Notepad++(Scintilla)와 Windows 표준 Edit 및 RichEdit에서 한 줄씩 스크롤한다. 그 밖의 앱에는 휠 입력을 보내므로 이동량이 다르거나 여러 번 눌러야 반응할 수 있다.


## 줄 선택

Shift+V → j → j → >> 순서로 세 줄을 한 단계 들여쓴다. 선택을 유지한 상태에서 >> 또는 <<를 반복할 수 있다. Ctrl+[로 선택을 해제한다. Scintilla와 표준 Edit는 선택을 다시 설정하며 VS Code는 기본 줄 들여쓰기 명령을 사용한다.

Shift+V → j → Ctrl+C → Ctrl+[ 순서로 현재 줄과 다음 줄을 복사한 후 선택을 해제한다. Scintilla와 표준 Edit에서는 다음 줄이 있으면 줄바꿈까지 선택한다. 다른 컨트롤에서는 Home, End, Shift와 방향키를 사용하므로 줄바꿈이 제외되거나 자동 줄바꿈 및 들여쓰기의 영향을 받을 수 있다. 선택 중에는 일반 문자 키를 차단한다. 선택 중 y는 복사 후 Normal로, d 또는 x는 잘라내기 후 Normal로 돌아간다. c는 선택한 줄을 한 줄로 비우고 Insert로 전환한다. p로 저장한 줄을 현재 줄 아래에 붙여넣을 수 있다. 일반 입력창에서는 위로 선택했을 때 삭제 후 빈 줄이 남을 수 있다.


## 단어와 줄 끝 삭제

### VS Code의 줄 단위 편집

Codex 입력창(ProseMirror)에서는 dd, yy와 줄 단위 p, P에 일반 입력창의 Home, End, 선택 및 클립보드 단축키를 사용한다. 자동 줄바꿈된 긴 문장은 화면에 보이는 줄을 기준으로 처리될 수 있다. 아래 전용 단축키는 코드 편집기에서 사용한다.

dd와 yy는 자동 줄바꿈과 관계없이 문서의 한 줄을 잘라내거나 복사한다. 줄 단위로 복사하거나 잘라낸 다음 p는 현재 줄 아래에, P는 위에 붙여넣는다. VS Code에서는 편집기에 커서가 하나일 때 동작한다. 다른 PC로 옮길 때 아래 항목을 기존 keybindings.json 배열에 추가한다.

```json
[
    {
        "key": "ctrl+alt+shift+f5",
        "command": "runCommands",
        "when": "editorTextFocus && !editorReadonly && !editorHasMultipleSelections",
        "args": { "commands": ["cancelSelection", "expandLineSelection", "editor.action.clipboardCutAction"] }
    },
    {
        "key": "ctrl+alt+shift+f4",
        "command": "runCommands",
        "when": "editorTextFocus && !editorHasMultipleSelections",
        "args": { "commands": ["cancelSelection", "expandLineSelection", "editor.action.clipboardCopyAction", "cursorLeft"] }
    },
    {
        "key": "ctrl+alt+shift+f3",
        "command": "runCommands",
        "when": "editorTextFocus && !editorReadonly && !editorHasMultipleSelections",
        "args": { "commands": ["cursorLineEnd", "editor.action.clipboardPasteAction"] }
    },
    {
        "key": "ctrl+alt+shift+f2",
        "command": "runCommands",
        "when": "editorTextFocus && !editorReadonly && !editorHasMultipleSelections",
        "args": { "commands": ["cursorLineStart", "editor.action.clipboardPasteAction"] }
    }
]
```


Notepad++에서 dd와 yy는 자동 줄바꿈과 관계없이 문서의 한 줄 전체를 처리한다. 공백이나 탭만 있는 줄도 다음 줄의 들여쓰기를 유지한다. 다중 커서 상태에서는 실행하지 않는다.

Normal에서 d를 누르고 0.8초 안에 w나 Shift+4를 누른다. Shift+D는 한 번에 줄 끝까지 삭제한다. p를 누르면 잘라낸 텍스트를 커서 위치에 붙여넣는다. dd와 달리 줄바꿈은 포함하지 않는다.

Scintilla는 편집기의 단어 경계를 따르고, 표준 Edit는 한글과 영문, 숫자, 밑줄을 단어 문자로 본다. 다른 앱에서는 Ctrl+Shift+오른쪽 또는 Shift+End로 선택 후 복사해 범위를 확인한다. 복사한 내용에 줄바꿈이 포함되면 삭제하지 않는다. 이 경우 선택과 클립보드 내용은 바뀔 수 있다.


## 문자 선택과 사각형 선택

- Normal에서 v를 누르면 커서 위치의 문자부터 선택한다. v → l → l → y 순서로 Scintilla에서 세 글자를 복사한다. 다른 앱은 Windows의 Shift+방향키 선택 방식을 따르므로 방향 전환과 범위가 다를 수 있다.
- Normal에서 Ctrl+V를 누르면 VS Code 본문과 Notepad++ 등 Scintilla 편집기에서 커서를 옮기지 않고 폭 0으로 사각형 선택을 시작한다. h는 왼쪽 한 글자, l은 오른쪽 한 글자를 선택한다. 반대 방향으로 돌아오면 다시 폭 0이 된다. 폭 0에서 y, d, x, c, ~는 동작하지 않는다. Ctrl+V → l → j → j → y 순서로 세 줄에서 한 열을 복사한다. 탭이나 폭이 다른 문자가 있으면 편집기의 열 계산에 따른다. 지원하지 않는 입력창에서는 안내만 표시한다.
- Ctrl+[ 또는 시작 키를 다시 눌러 취소한다. INSERT의 Ctrl+V는 붙여넣기다.
- y는 복사, d와 x는 잘라내기 후 Normal로 돌아간다. c는 선택을 잘라내고 Insert로 전환한다. 사각형의 경우 왼쪽 위 한 곳에서 입력을 시작하며 여러 줄에 동시에 입력하지 않는다. p는 앱의 붙여넣기 동작을 따른다.

## 여러 줄 앞에 같은 내용 넣기

1. Normal에서 Ctrl+V를 누르고 j 또는 k로 여러 줄을 선택한다. 열 너비는 h와 l로 조정한다.
2. Shift+I를 누르면 BLOCK INSERT가 된다. 선택한 글자를 남겨 두고 각 줄의 왼쪽 경계에 커서가 생긴다. 짧은 줄은 줄 끝, 빈 줄은 줄 처음에 삽입한다.
3. 문자열을 입력한다. 예를 들어 줄 시작에서 Ctrl+V → j → j → Shift+I → // 순서로 세 줄 앞에 //를 붙인다.
4. Ctrl+[로 종료하면 첫 줄에 커서 하나만 남는다. 다른 탭으로 이동하기 전에 종료한다.

Notepad++와 VS Code에서는 마지막 글자 뒤나 빈 줄에서도 Ctrl+V → Shift+I로 그 자리에 삽입할 수 있다. Ctrl+V 다음에 j나 k로 여러 줄을 지정하면 시작 열을 기준으로 삽입한다. 그 열보다 짧은 줄에는 공백을 채우지 않고 줄 끝에 삽입한다.

Scintilla와 VS Code 본문에서 지원한다. Scintilla에서 필요한 다중 입력과 붙여넣기 설정은 해당 편집 컨트롤에서 일시적으로 켰다가 종료 시 복원한다. 블록 c는 기존처럼 선택 내용을 지우고 한 곳에서 입력한다.

## VS Code 본문에서 블록 선택

- 편집할 텍스트에 커서를 놓고 Ctrl+[로 NORMAL에 진입한다. Ctrl+V를 한 번 누르고 Ctrl을 뗀 다음 j, k, h, l을 사용한다. Shift+I로 선택을 각 줄의 왼쪽 커서로 바꾼다. 입력 후 Ctrl+[로 종료한다.
- VS Code 기본 열 선택 단축키 Ctrl+Alt+Shift+방향키를 사용한다. Shift+I는 폭이 0이면 그 자리에 입력하고 선택이 있으면 왼쪽 경계로 이동한다. Ctrl+Alt+Shift+F6은 오른쪽으로 선택한 열을 줄이고, F10과 F11도 같은 조합으로 실제 선택이 있을 때만 복사와 왼쪽 경계 이동을 실행한다. 줄 끝과 빈 줄은 커서를 그대로 유지한다. 다른 PC에서도 아래 항목을 VS Code의 keybindings.json 배열에 추가한다. 단축키 재지정, 열 선택 모드 설정, 줄 길이와 탭에 따라 결과가 달라질 수 있다. 블록에서 0과 $는 Scintilla에서만 지원한다.
- 창을 기준으로 VS Code를 인식하므로 터미널, 검색창, 채팅 패널에 들어가기 전에는 INSERT로 전환한다. 선택이 화면에 표시되는지 확인한 뒤 편집한다. VS Code에서는 빈 선택에서 잘라내기를 실행하면 줄 전체가 잘릴 수 있다.

```json
[
    {
        "key":  "ctrl+alt+shift+f6",
        "command":  "cursorColumnSelectLeft",
        "when":  "editorTextFocus \u0026\u0026 editorHasSelection"
    },
    {
        "key":  "ctrl+alt+shift+f10",
        "command":  "editor.action.clipboardCopyAction",
        "when":  "editorTextFocus \u0026\u0026 editorHasSelection"
    },
    {
        "key":  "ctrl+alt+shift+f11",
        "command":  "cursorLeft",
        "when":  "editorTextFocus \u0026\u0026 editorHasSelection"
    }
]
```

## 명령별 지원 범위

새 명령은 Commands.ahk에 있다. VimMode.ahk와 같은 폴더에 둔다. 사용 환경에 따라 앱의 단축키나 편집 컨트롤 동작이 달라질 수 있다.

- 숫자는 줄 번호 이동에만 사용한다. 3dd 같은 반복은 지원하지 않는다. 숫자를 무시한 뒤 dd가 한 번 실행될 수 있다. 줄 복사는 yy만 사용한다.
- w와 b는 앱의 Ctrl+오른쪽과 Ctrl+왼쪽을 사용한다. 마침표나 밑줄을 단어 경계로 보는 기준은 앱마다 다르다. e는 Scintilla와 표준 Edit에서 단어 끝을 계산하고 다른 앱에서는 Ctrl+오른쪽과 왼쪽 키로 근사한다.
- zz, H, M, L은 Scintilla와 표준 Edit에서 지원한다. VS Code에서는 해당 기능을 지원하지 않는다. 접힌 줄과 자동 줄바꿈이 있으면 화면상 위치가 다를 수 있다.
- 줄 번호 이동은 Scintilla와 Edit에서 직접 처리하고 VS Code는 Ctrl+G로 열린 줄 이동 입력창의 콜론을 유지한 채 줄 번호를 입력한다. 숫자는 키보드 상단 또는 NumLock이 켜진 숫자 키패드로 입력하고 마지막 G만 Shift+G로 누른다. 다른 앱은 500번째 줄까지 Ctrl+Home과 아래 방향키로 이동한다.
- J, %, >>, <<는 Scintilla, 표준 Edit, VS Code 본문에서 사용한다. VS Code의 J는 End, Delete, 공백으로 처리하므로 들여쓰기가 남을 수 있고 마지막 줄에서는 공백이 들어갈 수 있다. %는 Scintilla와 Edit에서 현재 줄의 커서 위치부터 괄호를 찾고 VS Code에서는 기본 괄호 이동 명령을 사용한다.
- r은 Normal 상태에서 다음 한 글자를 최대 8초 기다린다. 영문과 기호 입력에 적합하며 한글 조합 입력은 보장하지 않는다. R은 Scintilla와 VS Code에서 지원한다. VS Code에서는 기본 삽입 상태에서 시작하고 다른 창으로 이동하기 전에 Ctrl+[로 종료한다.
- /, n, N, *는 앱의 Ctrl+F, F3, Shift+F3, Ctrl+F3를 사용한다. 검색 방향, 대소문자, 단어 일치 등은 앱 설정에 따른다. 이 단축키를 지원하는 편집기 본문에서 사용한다.
- yy 다음의 p는 아래, P는 위에 붙여넣는다. 문자 단위의 p와 P는 현재 Windows 입력 위치에 붙여넣는다. yw, ye, y$는 Windows 클립보드를 사용한다.

### Normal 모드 단어 이동

yw는 w가 도착할 위치까지 뒤 공백을 포함해 복사하고, ye는 e가 도착할 단어 끝까지 복사한다. 복사 후 커서는 원래 위치에 남는다. VS Code에서 줄 끝의 ye는 다음 줄 첫 단어까지 포함할 수 있다. Notepad++에서는 현재 줄 안에서만 복사한다. VS Code 본문에서 yw와 ye는 Ctrl+Alt+Shift+F1 및 F12로 선택하고 같은 조합의 F10과 F11로 복사와 커서 복귀를 수행한다. 다른 PC에서는 패키지의 VSCode\keybindings.example.json 항목을 기존 단축키 배열에 병합한다.

VS Code에서는 w, e, b에 각각 Ctrl+Alt+Shift+F9, F8, F7을 사용한다(세 키 모두 같은 보조키 조합). 다른 PC로 옮길 때는 아래 세 항목을 VS Code keybindings.json 배열에 추가한다. 구두점과 줄 경계의 처리는 편집기에 따라 다를 수 있다. 일반 입력창에서는 w와 e가 모두 Ctrl+오른쪽으로 동작할 수 있다.
```json
[
    {
        "key":  "ctrl+alt+shift+f9",
        "command":  "cursorWordStartRight",
        "when":  "editorTextFocus"
    },
    {
        "key":  "ctrl+alt+shift+f8",
        "command":  "cursorWordEndRight",
        "when":  "editorTextFocus"
    },
    {
        "key":  "ctrl+alt+shift+f7",
        "command":  "cursorWordStartLeft",
        "when":  "editorTextFocus"
    }
]
```
