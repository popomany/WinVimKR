#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook
; Keep a finite loop guard while tolerating queued repeats after a stall.
A_MaxHotkeysPerInterval := 500
; SendEvent keeps the hook installed while synthesizing editor keys.
SetKeyDelay(-1,-1)

; Disable a command by changing true to false.
keys := Map("h", true, "j", true, "k", true, "l", true,
            "e",true, "P",true, "r",true, "R",true, "J",true, "%",true,
            "zz",true, "numberG",true, "H",true, "M",true, "L",true,
            ">>",true, "<<",true, "yw",true, "ye",true, "y$",true,
            "/",true, "n",true, "N",true, "*",true,
            "dw", true, "D", true, "d$", true,
            "V", true, "v", true, "Ctrl+v", true, "BlockI", true,
            "Vy", true, "Vd", true, "Vc", true, "Vx", true,
            "Ctrl+f", true, "Ctrl+b", true, "Ctrl+e", true, "Ctrl+y", true,
            "o", true, "O", true, "I", true, "A", true, "gg", true, "G", true,
            "w", true, "b", true, "0", true, "^", true, "$", true, "a", false,
            "x", true, "dd", true, "yy", true, "p", true, "u", true, "Ctrl+r", true)
pending := ""
pendingTarget := ""
pendingTime := 0
motionKey := ""
pairTimeout := 800
motionTimeout := 2000
replaceSession := 0
oneChar := 0
searchWindow := 0
lineSeq := -1
mode := "INSERT"
visual := 0
A_IconTip := "vi - " mode
blockSession := 0
OnExit(CleanupVim)
#Include EditorShared.ahk
#Include DisplayLink.ahk
link := MapDisplay(DllCall("GetCurrentProcessId"),true)
workerPid := 0
vimMarkEnabled := true
vimMarkHeight := 3
A_TrayMenu.Add("Vim 커서 표시", ToggleVimMark)
A_TrayMenu.Check("Vim 커서 표시")
A_TrayMenu.Add("Vim 커서 얇게 (높이 2px)", ToggleThinMark)
shiftSpacePress := 0, badgeSuppressed := false
typingKeys := InputHook("V L0 I1")
typingKeys.KeyOpt("{All}", "N")
typingKeys.OnKeyDown := TrackBadgeTyping
typingKeys.Start()

; Suspend gates the preinstalled editing bank. The tray must not enable
; that bank in INSERT, so manual suspension has its own independent flag.
TraySetIcon(,,true)
A_TrayMenu.Delete("&Suspend Hotkeys")
A_TrayMenu.Add("&Suspend Hotkeys", ToggleBypass)
bypass := false
Suspend(true)
bindings := BuildBindings()
PublishMode()
StartDisplay()
SetTimer(StartDisplay,1000)

StartDisplay() {
    global workerPid
    if workerPid && ProcessExist(workerPid)
        return
    NumPut("UInt",0,link,4)
    ; Display startup failure must not abort key processing.
    try Run('"' A_AhkPath '" "' A_ScriptDir '\VimDisplay.ahk" ' DllCall("GetCurrentProcessId"),A_ScriptDir,,&workerPid)
}

DisplayEvent(event) {
    hwnd := NumGet(link,4,"UInt")
    if hwnd
        DllCall("PostMessageW","Ptr",hwnd,"UInt",0x8051,"UPtr",event,"Ptr",A_TickCount)
}

PublishMode() {
    for i, name in modes
        if mode = name {
            NumPut("UInt",i | (vimMarkEnabled<<8) | ((vimMarkHeight=2)<<9) | (badgeSuppressed<<10),link)
            return
        }
    throw Error("Unexpected mode",,mode)
}

ShowTip(msg) {
    Critical()
    seq := NumGet(link,16,"UInt")
    NumPut("UInt",seq+1,link,16)
    StrPut(SubStr(msg,1,495),link+20,500,"UTF-16")
    NumPut("UInt",seq+2,link,16)
    Critical("Off")
}
HideTip() => ShowTip("")

InVisual() => InStr(mode, "VISUAL") = 1
InNormal(*) => mode = "NORMAL" || InVisual()
IgnoreKey(*) {
    global pending
    pending := ""
}
ToggleThinMark(*) {
    global vimMarkHeight
    vimMarkHeight := vimMarkHeight = 3 ? 2 : 3
    PublishMode()
    A_TrayMenu.ToggleCheck("Vim 커서 얇게 (높이 2px)")
}

ToggleVimMark(*) {
    global vimMarkEnabled
    vimMarkEnabled := !vimMarkEnabled
    A_TrayMenu.ToggleCheck("Vim 커서 표시")
    PublishMode()
}

SetMode(next, fromClick := false) {
    NumPut("UInt",0,link,12)
    global mode, pending
    pending := ""
    old := mode
    if old = "REPLACE"
        StopOverwrite()
    if old = "ONE" && oneChar
        oneChar.Stop()
    if !fromClick && old = "SEARCH" && searchWindow = WinExist("A")
        SendEvent("{Esc}")
    if old = "BLOCK INSERT"
        FinishBlockInput(fromClick)
    SwitchBindings(next)
    PublishMode()
    A_IconTip := "vi - " mode
    if mode = "NORMAL" || mode = "INSERT" {
        SetTimer(HideTip, 0)
        HideTip()
        return
    }
    ShowTip(A_IconTip)
    SetTimer(HideTip, -700)
}
TrackBadgeTyping(ih, vk, sc) {
    if mode != "INSERT" && mode != "BLOCK INSERT" && mode != "REPLACE" && mode != "SEARCH"
        return
    if !(vk = 8 || vk = 13 || vk = 32 || vk = 46 || (vk >= 0x30 && vk <= 0x39)
        || (vk >= 0x41 && vk <= 0x5A) || (vk >= 0x60 && vk <= 0x6F)
        || (vk >= 0xBA && vk <= 0xC0) || (vk >= 0xDB && vk <= 0xDF) || vk = 0xE2)
        return
    if GetKeyState("Ctrl") || GetKeyState("Alt") || GetKeyState("LWin") || GetKeyState("RWin")
        || (vk = 32 && GetKeyState("Shift"))
        return
    NumPut("UInt",WinExist("A"),link,12)
    NumPut("UInt",A_TickCount,link,8)
}

#SuspendExempt True
; Let the application handle the original mouse event, including modifiers and drag.
~*LButton:: {
    DisplayEvent(2)
    global visual
    if mode = "INSERT"
        return
    visual := 0
    SetMode("INSERT", true)
}

~*LButton Up::DisplayEvent(3)

; Shift+Space toggles the IME. Preserve Shift for subsequent uppercase input.
; Defer the IME toggle until release; suppress repeats until Space is up.
+sc039:: {
    global shiftSpacePress
    if shiftSpacePress
        return
    shiftSpacePress := {start:A_TickCount, win:WinExist("A"), done:false}
    SetTimer(HideHeldBadge, -400)
}

#HotIf shiftSpacePress
*sc039::Return
*sc039 Up::FinishShiftSpace(true)
~*LShift Up::FinishShiftSpace(false)
~*RShift Up::FinishShiftSpace(false)
#HotIf

HideHeldBadge() {
    global badgeSuppressed
    if !shiftSpacePress || shiftSpacePress.done
        return
    badgeSuppressed := true
    PublishMode()
}
FinishShiftSpace(spaceUp) {
    global shiftSpacePress, badgeSuppressed
    press := shiftSpacePress
    if !press
        return
    if spaceUp
        shiftSpacePress := 0
    if press.done
        return
    press.done := true
    SetTimer(HideHeldBadge, 0)
    held := badgeSuppressed || A_TickCount - press.start >= 400
    badgeSuppressed := false
    PublishMode()
    if !held && press.win = WinExist("A") {
        DisplayEvent(1)
        SendEvent("{Blind}{vk15}")
    }
}

~*vk15::DisplayEvent(1)

; Block Alt+= (Korean IME width toggle) in every mode.
!sc00D:: {
    IgnoreKey()
    DisplayEvent(4)
}
!sc00D Up::return

^vkDB::EndVisual("NORMAL")
#SuspendExempt False

ToggleBypass(*) {
    global bypass
    if !bypass
        SetMode("INSERT")
    bypass := !bypass
    for k in ["~*LButton","~*LButton Up","+sc039","~*vk15","!sc00D","!sc00D Up","^vkDB"]
        Hotkey(k,bypass ? "Off" : "On")
    A_TrayMenu.ToggleCheck("&Suspend Hotkeys")
}


; One unconditional hook variant per key. No per-keystroke mode expression.
BuildBindings() {
    tables := Map()
    for _, name in modes
        tables[name] := Map()
    for name, table in tables {
        normal := name = "NORMAL"
        visualMode := InStr(name,"VISUAL") = 1
        if normal || visualMode {
            for k in StrSplit("abcdefghijklmnopqrstuvwxyz0123456789")
                table[k] := table["+" k] := IgnoreKey
            for k in StrSplit("Space Tab Enter NumpadEnter NumpadDot NumpadAdd NumpadSub NumpadMult NumpadDiv vkBA vkBB vkBC vkBD vkBE vkBF vkDB vkDC vkDD vkDE vkE2 vkC0", " ") {
                table[k = "Space" ? "sc039" : k] := IgnoreKey
                if k != "Space" && k != "vkBC" && k != "vkBE"
                    table["+" k] := IgnoreKey
            }
        }
        if name = "NORMAL"
            table["CapsLock"] := CyclePolicy
        if name = "NORMAL" && keys["v"]
            table["v"] := (*) => StartSelection(false)
        if name = "NORMAL" && keys["Ctrl+v"]
            table["^v"] := (*) => StartSelection(true)
        if name = "VISUAL BLOCK" && keys["BlockI"]
            table["+i"] := (*) => BeginBlockInput()
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["v"] := (*) => EndVisual("NORMAL")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["^v"] := (*) => EndVisual("NORMAL")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["h"] := (*) => ExtendSelection("h")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["j"] := (*) => ExtendSelection("j")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["k"] := (*) => ExtendSelection("k")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["l"] := (*) => ExtendSelection("l")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["0"] := (*) => ExtendSelection("0")
        if name = "VISUAL" || name = "VISUAL BLOCK"
            table["+4"] := (*) => ExtendSelection("$")
        if name = "VISUAL"
            table["w"] := (*) => ExtendSelection("w")
        if name = "VISUAL"
            table["b"] := (*) => ExtendSelection("b")
        if name = "NORMAL" && keys["V"]
            table["+v"] := EnterLineVisual
        if name = "VISUAL LINE"
            table["+v"] := LeaveLineVisual
        if name = "VISUAL LINE"
            table["j"] := (*) => MoveVisual(1)
        if name = "VISUAL LINE"
            table["k"] := (*) => MoveVisual(-1)
        if (normal || visualMode)
            table["vkC0"] := IgnoreKey
        if name = "NORMAL"
            table["+vkC0"] := IgnoreKey
        if visualMode
            table["+vkC0"] := (*) => ToggleVisualCase()
        if visualMode && keys["Vy"]
            table["y"] := (*) => VisualAction("y")
        if visualMode && keys["Vd"]
            table["d"] := (*) => VisualAction("d")
        if visualMode && keys["Vx"]
            table["x"] := (*) => VisualAction("d")
        if visualMode && keys["Vc"]
            table["c"] := (*) => VisualAction("c")
        if name = "NORMAL"
            table["i"] := EnterInsert
        if name = "NORMAL" && keys["a"]
            table["a"] := AppendAfter
        if name = "NORMAL" && keys["I"]
            table["+i"] := (*) => StartInsert("{Home}")
        if name = "NORMAL" && keys["A"]
            table["+a"] := (*) => StartInsert("{End}")
        if name = "NORMAL" && keys["o"]
            table["o"] := (*) => OpenLine(false)
        if name = "NORMAL" && keys["O"]
            table["+o"] := (*) => OpenLine(true)
        if name = "NORMAL" && keys["gg"]
            table["g"] := (*) => DoubleKey("g")
        if name = "NORMAL" && keys["G"]
            table["+g"] := (*) => JumpToLine()
        if name = "NORMAL" && keys["Ctrl+f"]
            table["^f"] := (*) => SendEvent("{PgDn}")
        if name = "NORMAL" && keys["Ctrl+b"]
            table["^b"] := (*) => SendEvent("{PgUp}")
        if name = "NORMAL" && keys["Ctrl+e"]
            table["^e"] := (*) => ScrollLine(1)
        if name = "NORMAL" && keys["Ctrl+y"]
            table["^y"] := (*) => ScrollLine(-1)
        if name = "NORMAL" && keys["h"]
            table["h"] := (*) => SendEvent("{Left}")
        if name = "NORMAL" && keys["j"]
            table["j"] := (*) => SendEvent("{Down}")
        if name = "NORMAL" && keys["k"]
            table["k"] := (*) => SendEvent("{Up}")
        if name = "NORMAL" && keys["l"]
            table["l"] := (*) => SendEvent("{Right}")
        if name = "NORMAL" && (keys["w"] || keys["dw"] || keys["yw"])
            table["w"] := (*) => OperatorMotion("w")
        if name = "NORMAL" && keys["b"]
            table["b"] := (*) => WordStart("b")
        if name = "NORMAL" || name = "VISUAL LINE"
            table["0"] := (*) => CollectLine("0")
        if name = "NORMAL" && keys["^"]
            table["+6"] := (*) => GoLineStart(true)
        if name = "NORMAL" && (keys["$"] || keys["d$"] || keys["y$"])
            table["+4"] := (*) => OperatorMotion("$")
        if name = "NORMAL" && keys["D"]
            table["+d"] := DeleteRest
        if name = "NORMAL" && keys["x"]
            table["x"] := (*) => SendEvent("{Delete}")
        if name = "NORMAL" && keys["u"]
            table["u"] := (*) => SendEvent("^z")
        if name = "NORMAL" && keys["Ctrl+r"]
            table["^r"] := RedoEdit
        if name = "NORMAL" && (keys["dd"] || keys["dw"] || keys["d$"])
            table["d"] := (*) => DoubleKey("d")
        if name = "NORMAL" && (keys["yy"] || keys["yw"] || keys["ye"] || keys["y$"])
            table["y"] := (*) => DoubleKey("y")
        if name = "NORMAL" && keys["p"]
            table["p"] := (*) => Paste()
        if (normal || visualMode)
            table["1"] := (*) => CollectLine("1")
        if (normal || visualMode)
            table["2"] := (*) => CollectLine("2")
        if (normal || visualMode)
            table["3"] := (*) => CollectLine("3")
        if (normal || visualMode)
            table["4"] := (*) => CollectLine("4")
        if (normal || visualMode)
            table["5"] := (*) => CollectLine("5")
        if (normal || visualMode)
            table["6"] := (*) => CollectLine("6")
        if (normal || visualMode)
            table["7"] := (*) => CollectLine("7")
        if (normal || visualMode)
            table["8"] := (*) => CollectLine("8")
        if (normal || visualMode)
            table["9"] := (*) => CollectLine("9")
        if (normal || visualMode)
            table["Numpad0"] := (*) => CollectLine("0")
        if (normal || visualMode)
            table["Numpad1"] := (*) => CollectLine("1")
        if (normal || visualMode)
            table["Numpad2"] := (*) => CollectLine("2")
        if (normal || visualMode)
            table["Numpad3"] := (*) => CollectLine("3")
        if (normal || visualMode)
            table["Numpad4"] := (*) => CollectLine("4")
        if (normal || visualMode)
            table["Numpad5"] := (*) => CollectLine("5")
        if (normal || visualMode)
            table["Numpad6"] := (*) => CollectLine("6")
        if (normal || visualMode)
            table["Numpad7"] := (*) => CollectLine("7")
        if (normal || visualMode)
            table["Numpad8"] := (*) => CollectLine("8")
        if (normal || visualMode)
            table["Numpad9"] := (*) => CollectLine("9")
        if name = "NORMAL" && (keys["e"] || keys["ye"])
            table["e"] := (*) => OperatorMotion("e")
        if name = "NORMAL" && keys["P"]
            table["+p"] := (*) => Paste(true)
        if name = "NORMAL" && keys["r"]
            table["r"] := (*) => ReplaceOne()
        if name = "NORMAL" && keys["R"]
            table["+r"] := (*) => BeginOverwrite()
        if name = "NORMAL" && keys["J"]
            table["+j"] := (*) => EditorCommand("J")
        if name = "NORMAL" && keys["%"]
            table["+5"] := (*) => EditorCommand("%")
        if name = "NORMAL" && keys["zz"]
            table["z"] := (*) => DoubleKey("z")
        if name = "NORMAL" && keys["H"]
            table["+h"] := (*) => ViewMotion("H")
        if name = "NORMAL" && keys["M"]
            table["+m"] := (*) => ViewMotion("M")
        if name = "NORMAL" && keys["L"]
            table["+l"] := (*) => ViewMotion("L")
        if (normal || visualMode)
            table["+SC034"] := (*) => IndentKey(true)
        if (normal || visualMode)
            table["+SC033"] := (*) => IndentKey(false)
        if name = "NORMAL" && keys["/"]
            table["vkBF"] := (*) => BeginFind()
        if name = "NORMAL" && keys["n"]
            table["n"] := (*) => SendEvent("{F3}")
        if name = "NORMAL" && keys["N"]
            table["+n"] := (*) => SendEvent("+{F3}")
        if name = "NORMAL" && keys["*"]
            table["+8"] := (*) => SendEvent("^{F3}")
        if name = "SEARCH"
            table["Enter"] := (*) => SubmitFind()
        if name = "SEARCH"
            table["NumpadEnter"] := (*) => SubmitFind()
    }
    registered := Map()
    for _, table in tables
        for k in table
            if !registered.Has(k) {
                Hotkey("$" k, DispatchKey.Bind(k), tables["NORMAL"].Has(k) ? "On S0" : "Off S0")
                registered[k] := true
            }
    return tables
}

DispatchKey(k, *) {
    action := bindings[mode].Get(k, IgnoreKey)
    action()
}

SwitchBindings(next) {
    global mode
    static bank := "NORMAL"
    if mode = next
        return
    Critical()
    try {
        ; Search needs only the two Enter keys while the editing bank sleeps.
        if mode = "SEARCH" || next = "SEARCH" {
            for k in ["Enter","NumpadEnter"]
                Hotkey("$" k,, next = "SEARCH" ? "S On" : "S0 On")
        }
        if next = "NORMAL" || InStr(next,"VISUAL") = 1 {
            ; Only a few modifier combinations differ between visual modes.
            if bank != next {
                for k in bindings[next]
                    if !bindings[bank].Has(k)
                        Hotkey("$" k,"On")
                for k in bindings[bank]
                    if !bindings[next].Has(k)
                        Hotkey("$" k,"Off")
                bank := next
            }
            mode := next
            if A_IsSuspended
                Suspend(false)
        } else {
            if !A_IsSuspended
                Suspend(true)
            mode := next
        }
    } finally {
        Critical("Off")
    }
}

CyclePolicy(*) {
    IgnoreKey()
    DisplayEvent(5)
    KeyWait("CapsLock")
}

EnterLineVisual(*) {
    BeginVisual()
    KeyWait("v")
}

LeaveLineVisual(*) {
    EndVisual("NORMAL")
    KeyWait("v")
}

EnterInsert(*) {
    SetMode("INSERT")
    KeyWait("i")
}

AppendAfter(*) {
    SendEvent("{Right}")
    SetMode("INSERT")
    KeyWait("a")
}

DeleteRest(*) {
    IgnoreKey()
    CutForward(false)
    KeyWait("d")
}

RedoEdit(*) {
    IgnoreKey()
    ; #UseHook keeps this synthetic Ctrl+Y out of the scroll hotkey.
    SendEvent("^y")
}
NewRange(hwnd) {
    cls := WinGetClass(hwnd)
    anchor := 0
    if cls = "Scintilla"
        anchor := EditorMsg(hwnd, 2166, EditorMsg(hwnd, 2008))
    else if cls = "Edit"
        anchor := EditorMsg(hwnd, 0xC9, -1)
    return {hwnd: hwnd, cls: cls, anchor: anchor, row: anchor, start: 0}
}

SelectRows(r, delta) {
    h := r.hwnd
    sci := r.cls = "Scintilla"
    if !sci && r.cls != "Edit" {
        ; Rebuild from the original end when reversing the selection.
        reset := delta = 0 ? "" : (r.row < 0 ? "{Right}" : "{Left}")
        r.row += delta
        if r.row < 0
            SendEvent(reset "{End}+{Up " Abs(r.row) "}+{Home}")
        else
            SendEvent(reset "{Home}" (r.row ? "+{Down " r.row "}" : "") "+{End}")
        return
    }
    count := EditorMsg(h, sci ? 2154 : 0xBA)
    r.row := Max(0, Min(count - 1, r.row + delta))
    first := Min(r.anchor, r.row)
    after := Max(r.anchor, r.row) + 1
    indexMsg := sci ? 2167 : 0xBB
    r.start := EditorMsg(h, indexMsg, first)
    stop := after < count ? EditorMsg(h, indexMsg, after) : EditorMsg(h, sci ? 2006 : 0xE)
    r.stop := stop
    r.last := after = count
    reverse := r.row < r.anchor
    EditorMsg(h, sci ? 2160 : 0xB1, reverse ? stop : r.start, reverse ? r.start : stop)
    if !sci
        EditorMsg(h, 0xB7)
}

BeginVisual() {
    global visual
    try {
        win := WinExist("A")
        h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        visual := NewRange(h)
        visual.win := win
        SelectRows(visual, 0)
        SetMode("VISUAL LINE")
    }
}

; Scintilla offsets are bytes. Move by characters and compute columns in the editor.
StartSelection(block) {
    global visual
    try {
        win := WinExist("A")
        h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        r := NewRange(h)
        r.win := win
        r.block := block
        if block && r.cls != "Scintilla" && IsCodeWindow(win) {
            ; VS Code exposes column selection via Ctrl+Alt+Shift+Arrow.
            r.codeBlock := true
            r.width := 0
            r.thin := true
        } else if block && r.cls != "Scintilla" {
            ShowTip("Visual Block - Scintilla / VS Code only")
            SetTimer(HideTip, -1400)
            return
        } else if r.cls = "Scintilla" {
            r.origin := EditorMsg(h, 2008)
            r.tip := r.origin
            r.col := EditorMsg(h, 2129, r.origin)
            r.originCol := r.col
            if block {
                DrawBlock(r)
            } else
                DrawText(r)
        } else {
            SendEvent("+{Right}")
            if r.cls = "Edit"
                UpdateEditRange(r)
        }
        visual := r
        SetMode(block ? "VISUAL BLOCK" : "VISUAL")
        KeyWait("v")
    } catch {
        ShowTip("Selection unavailable")
        SetTimer(HideTip, -1000)
    }
}


MoveCodeBlock(r, key) {
    static arrows := Map("h", "Left", "l", "Right", "j", "Down", "k", "Up")
    if !arrows.Has(key)
        return
    if key = "l" || key = "h" {
        r.width += (key = "l" ? 1 : -1)
        r.thin := r.width = 0
    }
    SendEvent("^!+{" arrows[key] "}")
}

UpdateEditRange(r) {
    a := Buffer(4), b := Buffer(4)
    EditorMsg(r.hwnd, 0xB0, a.Ptr, b.Ptr)
    r.start := NumGet(a, 0, "UInt")
    r.stop := NumGet(b, 0, "UInt")
}

DrawText(r) {
    h := r.hwnd
    r.start := Min(r.origin, r.tip)
    r.stop := EditorMsg(h, 2418, Max(r.origin, r.tip))
    backwards := r.tip < r.origin
    EditorMsg(h, 2160, backwards ? r.stop : r.start, backwards ? r.start : r.stop)
}

DrawBlock(r) {
    h := r.hwnd
    ; Both endpoints are insertion positions, including at EOL.
    r.thin := r.col = r.originCol
    r.rectAnchor := r.origin
    r.rectCaret := r.tip
    EditorMsg(h, 2590, r.rectAnchor)
    EditorMsg(h, 2588, r.rectCaret)
    if r.tip = LineEnd(r, r.row)
        EditorMsg(h, 2592, Max(0, r.col - EditorMsg(h, 2129, r.tip)))
    r.start := EditorMsg(h, 2456, Min(r.anchor, r.row), Min(r.col, r.originCol))
    r.stop := Max(r.rectAnchor, r.rectCaret)
    EditorMsg(h, 2169)
}

CollapseBlock(r) {
    if r.HasOwnProp("codeBlock") {
        SendEvent(r.thin ? "{Esc}" : "^!+{F11}{Esc}")
        return
    }
    EditorMsg(r.hwnd, 2659, 0)
    EditorMsg(r.hwnd, 2160, r.start, r.start)
}

CleanupVim(*) {
    StopOverwrite()
    FinishBlockInput()
}

BeginBlockInput() {
    global visual, blockSession
    r := visual
    try {
        if !SameEditor() || !RangeMatches(r)
            return
        if r.HasOwnProp("codeBlock") {
            ; Shrink to the anchor column only while VS Code has a selection.
            ; Plain Left on an empty range crosses EOL or moves to the previous line.
            if r.width > 0
                SendEvent("^!+{F6 " r.width "}")
            else if r.width < 0
                SendEvent("^!+{F11}")
            blockSession := r
            visual := 0
            SetMode("BLOCK INSERT")
            return
        }
        h := r.hwnd
        if EditorMsg(h, 2140)
            throw Error("Read-only")
        count := EditorMsg(h, 2570)
        if count != Abs(r.row - r.anchor) + 1
            throw Error("Incomplete rectangle")
        ; Use the actual left edge of each selected row, including short lines.
        points := []
        Loop count {
            if r.thin
                points.Push(EditorMsg(h, 2456, Min(r.anchor, r.row) + A_Index - 1, r.originCol))
            else
                points.Push(EditorMsg(h, 2585, A_Index - 1))
        }
        if !SameEditor() || !RangeMatches(r)
            return
        blockSession := {hwnd:h, doc:EditorMsg(h, 2357), multi:EditorMsg(h, 2564),
            typing:EditorMsg(h, 2566), paste:EditorMsg(h, 2615)}
        if !blockSession.multi
            EditorMsg(h, 2563, 1)
        if !blockSession.typing
            EditorMsg(h, 2565, 1)
        if !blockSession.paste
            EditorMsg(h, 2614, 1)
        EditorMsg(h, 2659, 0)
        for n, pos in points
            EditorMsg(h, n = 1 ? 2572 : 2573, pos, pos)
        if EditorMsg(h, 2570) != count || !EditorMsg(h, 2650) || !EditorMsg(h, 2566)
            throw Error("Cannot create insertion points")
        EditorMsg(h, 2574, points[1] <= points[count] ? 0 : count - 1)
        visual := 0
        SetMode("BLOCK INSERT")
    } catch {
        if blockSession {
            FinishBlockInput()
            visual := 0
            SetMode("NORMAL")
        }
        ShowTip("Block insert unavailable")
        SetTimer(HideTip, -1200)
    }
}

FinishBlockInput(fromClick := false) {
    global blockSession
    if !blockSession
        return
    state := blockSession
    blockSession := 0
    if state.HasOwnProp("codeBlock") {
        if !fromClick && WinExist("A") = state.win && IsCodeWindow(state.win)
            SendEvent("{Esc}{Esc}")
        return
    }
    h := state.hwnd
    if !DllCall("IsWindow", "Ptr", h) || WinGetClass(h) != "Scintilla"
        return
    try {
        count := EditorMsg(h, 2570)
        if !fromClick && EditorMsg(h, 2357) = state.doc && count > 1 {
            top := Min(EditorMsg(h, 2577, 0), EditorMsg(h, 2577, count - 1))
            EditorMsg(h, 2160, top, top)
        }
    } catch {
        ; The original editor may already be closing.
    } finally {
        if !state.paste
            try EditorMsg(h, 2614, 0)
        if !state.typing
            try EditorMsg(h, 2565, 0)
        if !state.multi
            try EditorMsg(h, 2563, 0)
    }
}

ExtendSelection(key) {
    static motions := Map("h","+{Left}", "l","+{Right}", "j","+{Down}", "k","+{Up}",
        "w","^+{Right}", "b","^+{Left}", "0","+{Home}", "$","+{End}")
    if !SameEditor()
        return EndVisual("NORMAL")
    r := visual
    h := r.hwnd
    try {
        if r.HasOwnProp("codeBlock")
            return MoveCodeBlock(r, key)
        if r.cls != "Scintilla" {
            SendEvent(motions[key])
            if r.cls = "Edit"
                UpdateEditRange(r)
            return
        }
        if !RangeMatches(r)
            return EndVisual("NORMAL")
        vertical := key = "j" || key = "k"
        if vertical {
            r.row := Max(0, Min(EditorMsg(h, 2154)-1, r.row + (key = "j" ? 1 : -1)))
            r.tip := EditorMsg(h, 2456, r.row, r.col)
        } else if key = "w" || key = "b" {
            EditorMsg(h, 2160, r.tip, r.tip)
            EditorMsg(h, key = "w" ? 2310 : 2308)
            r.tip := EditorMsg(h, 2008)
            r.row := EditorMsg(h, 2166, r.tip)
        } else if key = "0"
            r.tip := EditorMsg(h, 2167, r.row)
        else if key = "$"
            r.tip := LineEnd(r, r.row)
        else
            r.tip := EditorMsg(h, key = "h" ? 2417 : 2418, r.tip)
        first := EditorMsg(h, 2167, r.row)
        last := LineEnd(r, r.row)
        limit := r.block ? last : EditorMsg(h, 2417, last)
        r.tip := Max(first, Min(r.tip, limit))
        if !vertical
            r.col := EditorMsg(h, 2129, r.tip)
        if r.block
            DrawBlock(r)
        else
            DrawText(r)
    } catch {
        EndVisual("NORMAL")
    }
}

RangeMatches(r) {
    h := r.hwnd
    if r.HasOwnProp("codeBlock")
        return WinExist("A") = r.win && IsCodeWindow(r.win)
    if r.HasOwnProp("block") && r.block
        return EditorMsg(h, 2423) = 1 && EditorMsg(h, 2591) = r.rectAnchor && EditorMsg(h, 2589) = r.rectCaret
    if r.cls = "Scintilla"
        return EditorMsg(h, 2143) = r.start && EditorMsg(h, 2145) = r.stop
    if r.cls = "Edit" {
        a := Buffer(4), b := Buffer(4)
        EditorMsg(h, 0xB0, a.Ptr, b.Ptr)
        return NumGet(a, 0, "UInt") = r.start && NumGet(b, 0, "UInt") = r.stop
    }
    return true
}

LineEnd(r, row) {
    if r.cls = "Scintilla"
        return EditorMsg(r.hwnd, 2136, row)
    start := EditorMsg(r.hwnd, 0xBB, row)
    return start + EditorMsg(r.hwnd, 0xC1, start)
}

ClearRows(r, change) {
    ; Keep the last line break for c. At EOF, d removes the preceding break.
    first := Min(r.anchor, r.row)
    start := r.start, stop := r.stop
    if change
        stop := LineEnd(r, Max(r.anchor, r.row))
    else if r.last && first > 0
        start := LineEnd(r, first - 1)
    sci := r.cls = "Scintilla"
    EditorMsg(r.hwnd, sci ? 2160 : 0xB1, start, stop)
    if stop > start
        EditorMsg(r.hwnd, sci ? 2180 : 0x303)
}

; Toggle only the active Visual selection. Leave normal-mode ~ disabled.
ToggleVisualCase() {
    global visual
    r := visual
    if r && r.HasOwnProp("thin") && r.thin
        return
    try {
        if !SameEditor() || !RangeMatches(r)
            return Notice("Selection changed")
        h := r.hwnd
        if r.cls = "Scintilla" {
            if EditorMsg(h, 2140) || EditorMsg(h, 2650)
                return EndVisual("NORMAL")
            if WinGetProcessName(r.win) = "notepad++.exe" {
                ; WM_COMMAND / IDM_EDIT_INVERTCASE handles rectangular selections too.
                EditorMsg(r.win, 0x111, 42071)
                return EndVisual("NORMAL")
            }
            if mode = "VISUAL BLOCK"
                return Notice("Block case unavailable in this editor")
        }
        if r.cls = "Edit" {
            if WinGetStyle(h) & 0x820 || r.start = r.stop
                return EndVisual("NORMAL")
            old := SubStr(ControlGetText(h), r.start + 1, r.stop - r.start)
            updated := SwapLetterCase(old)
            if !(updated == old) && SameEditor() && RangeMatches(r)
                ControlEdit(h, updated)
            return EndVisual("NORMAL")
        }
        SwapCopiedSelection(r)
    } catch {
        Notice("Case conversion unavailable")
    }
}

SwapLetterCase(value) {
    result := ""
    Loop Parse value
        result .= IsUpper(A_LoopField) ? StrLower(A_LoopField) : StrUpper(A_LoopField)
    return result
}

SwapCopiedSelection(r) {
    global visual, lineSeq
    ; Give VS Code time to apply the last column-selection motion.
    if r.HasOwnProp("codeBlock")
        Sleep(120)
    before := ClipSeq()
    saved := ClipboardAll()
    wasLine := before = lineSeq
    owned := -1
    try {
        if ClipSeq() != before || visual != r || !SameEditor() || !RangeMatches(r)
            return
        SendEvent(r.HasOwnProp("codeBlock") ? "^!+{F10}" : "^c")
        Loop 40 {
            Sleep(10)
            if ClipSeq() != before && DllCall("IsClipboardFormatAvailable", "UInt", 13)
                break
        }
        if ClipSeq() = before || !SameEditor() || visual != r || !RangeMatches(r)
            return Notice("Selection unavailable")
        owner := DllCall("GetClipboardOwner", "Ptr")
        if owner && WinGetPID(owner) != WinGetPID(r.win)
            return Notice("Clipboard changed")
        owned := ClipSeq()
        old := A_Clipboard
        ; VS Code may copy an entire line when no text is selected.
        if old = "" || (IsCodeWindow(r.win) && !r.HasOwnProp("codeBlock") && RegExMatch(old, "^[^\r\n]*\R\z"))
            return EndVisual("NORMAL")
        updated := SwapLetterCase(old)
        if updated == old
            return EndVisual("NORMAL")
        if ClipSeq() != owned || !SameEditor() || visual != r || !RangeMatches(r)
            return Notice("Selection changed")
        A_Clipboard := updated
        owned := ClipSeq()
        if !SameEditor() || visual != r || !RangeMatches(r)
            return
        Sleep(35)
        if ClipSeq() != owned || visual != r || !SameEditor()
            return
        SendEvent("^v")
        Sleep(180)
        if visual = r && SameEditor() {
            if r.HasOwnProp("codeBlock")
                SendEvent("{Esc}")
            visual := 0
            SetMode("NORMAL")
        }
    } finally {
        if owned = ClipSeq() {
            A_Clipboard := saved
            if wasLine
                lineSeq := ClipSeq()
        }
    }
}


VisualAction(action) {
    global visual, lineSeq
    r := visual
    if r && r.HasOwnProp("thin") && r.thin
        return
    try {
        if !SameEditor() || !RangeMatches(r)
            return
        native := r.HasOwnProp("stop")
        sci := r.cls = "Scintilla"
        if native && action != "y" && (sci ? EditorMsg(r.hwnd, 2140) : (WinGetStyle(r.hwnd) & 0x800))
            return
        before := ClipSeq()
        if mode != "VISUAL LINE" && native && (sci ? EditorMsg(r.hwnd, 2650) : r.start = r.stop)
            return
        if native && r.start = r.stop && mode = "VISUAL LINE"
            A_Clipboard := "`r`n"
        else if native
            EditorMsg(r.hwnd, sci ? 2178 : 0x301)
        else
            SendEvent(r.HasOwnProp("codeBlock") ? "^!+{F10}" : "^c")
        Loop 30 {
            if ClipSeq() != before && DllCall("IsClipboardFormatAvailable", "UInt", 13)
                break
            Sleep(10)
            if native && r.start != r.stop && A_Index = 10 && ClipSeq() = before && SameEditor() && visual = r && RangeMatches(r)
                EditorMsg(r.hwnd, sci ? 2178 : 0x301)
        }
        if ClipSeq() = before || !DllCall("IsClipboardFormatAvailable", "UInt", 13)
            return
        if !InVisual() || visual != r || !SameEditor() || !RangeMatches(r)
            return
        lineSeq := mode = "VISUAL LINE" ? ClipSeq() : -1
        if action = "y"
            return EndVisual("NORMAL")
        if mode != "VISUAL LINE" {
            if native {
                EditorMsg(r.hwnd, sci ? 2180 : 0x303)
                if r.block
                    CollapseBlock(r)
            } else if r.HasOwnProp("codeBlock")
                SendEvent("^x{Esc}")
            else
                SendEvent("^x")
        } else if native
            ClearRows(r, action = "c")
        else {
            ; Generic selection ends before the last line break.
            SendEvent(action = "d" && r.row >= 0 ? "+{Right}^x" : "^x")
            lineSeq := ClipSeq()
        }
        visual := 0
        SetMode(action = "c" ? "INSERT" : "NORMAL")
    } catch {
        ShowTip("Selection unavailable")
        SetTimer(HideTip, -1000)
    }
}

SameEditor() {
    try {
        return visual && WinExist("A") = visual.win && EditorTarget(visual.win) = visual.hwnd
    }
    return false
}

MoveVisual(delta) {
    if SameEditor() {
        try {
            SelectRows(visual, delta)
            return
        }
    }
    EndVisual("NORMAL")
}

EndVisual(next) {
    global visual
    if InVisual() && SameEditor() {
        try {
            if mode = "VISUAL BLOCK"
                CollapseBlock(visual)
            else if visual.cls = "Scintilla" || visual.cls = "Edit"
                EditorMsg(visual.hwnd, visual.cls = "Scintilla" ? 2160 : 0xB1, visual.start, visual.start)
            else
                SendEvent("{Left}")
        }
    }
    visual := 0
    SetMode(next)
}

IsEditClass(cls) => RegExMatch(cls, "i)^(Edit$|RichEdit)")

EditorTarget(win) {
    focused := ControlGetFocus("ahk_id " win)
    if focused
        return focused
    ; Without focus, never choose arbitrarily between multiple editors.
    candidate := 0
    for child in WinGetControlsHwnd(win) {
        if !DllCall("IsWindowVisible", "Ptr", child)
            continue
        cls := WinGetClass(child)
        if cls != "Scintilla" && !(IsEditClass(cls) && (WinGetStyle(child) & 4))
            continue
        if candidate
            return 0
        candidate := child
    }
    return candidate ? candidate : win
}

ScrollLine(direction) {
    try {
        win := WinExist("A")
        if !win
            return
        hwnd := EditorTarget(win)
        if !hwnd || WinExist("A") != win
            return
        cls := WinGetClass(hwnd)
        if cls = "Scintilla" {
            ; SCI_LINESCROLL scrolls display lines, independent of wheel settings.
            SendMessage(2168, 0, direction,, "ahk_id " hwnd,,,, 150)
            return
        }
        if IsEditClass(cls) {
            ScrollEdit(hwnd, direction)
            return
        }
        ; Wheel messages omit MK_CONTROL so Ctrl does not trigger zoom.
        CoordMode("Caret", "Screen")
        if !CaretGetPos(&x, &y) {
            WinGetPos(&left, &top, &width, &height, "ahk_id " hwnd)
            x := left + width // 2
            y := top + height // 2
        }
        lines := 0
        DllCall("SystemParametersInfoW", "UInt", 0x68, "UInt", 0, "UInt*", &lines, "UInt", 0)
        if WinExist("A") = win
            PostMessage(0x20A, WheelParam(direction, lines), ((y & 0xffff) << 16) | (x & 0xffff),, "ahk_id " hwnd)
    }
}

WheelParam(direction, lines) {
    step := lines > 0 && lines <= 120 ? Round(120 / lines) : 120
    return ((-direction * step) & 0xffff) << 16
}

ScrollEdit(hwnd, direction) {
    ; EM_LINESCROLL moves the viewport without changing the selection.
    SendMessage(0xB6, 0, direction,, "ahk_id " hwnd,,,, 150)
}

FocusId() {
    try {
        hwnd := WinExist("A")
        return hwnd ":" ControlGetFocus("ahk_id " hwnd)
    } catch {
        return ""
    }
}

DoubleKey(key) {
    global pending, pendingTarget, pendingTime
    focus := FocusId()
    if (pending = key && focus != "" && focus = pendingTarget && A_TickCount - pendingTime < pairTimeout
        && A_PriorKey = key && A_PriorHotkey = A_ThisHotkey) {
        pending := ""
        if key = "g"
            SendEvent("^{Home}")
        else if key = "z"
            ViewMotion("zz")
        else if keys[key key]
            LineCommand(key)
    } else {
        pending := key
        pendingTarget := focus
        pendingTime := A_TickCount
    }
    KeyWait(key)
}

OperatorMotion(key) {
    global pending
    prior := A_PriorKey
    op := pending
    paired := (op = "d" || op = "y") && LTrim(A_PriorHotkey,"$") = op && A_TickCount - pendingTime < pairTimeout
        && (prior = op || (key = "$" && (prior = "LShift" || prior = "RShift")))
        && pendingTarget != "" && pendingTarget = FocusId()
    pending := ""
    if paired && keys.Has(op key) && keys[op key] {
        CutForward(key != "$", op = "y", key = "e")
        KeyWait(key = "$" ? "4" : key)
    } else if keys[key]
        key = "w" ? WordStart("w") : key = "e" ? EditorCommand("e") : SendEvent("{End}")
}

GoLineStart(skipIndent) {
    IgnoreKey()
    try {
        win := WinExist("A")
        h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        cls := WinGetClass(h)
        if cls = "Scintilla" {
            row := EditorMsg(h, 2166, EditorMsg(h, 2008))
            ; SCI_GETLINEINDENTPOSITION / SCI_POSITIONFROMLINE
            pos := EditorMsg(h, skipIndent ? 2128 : 2167, row)
            if pos >= 0
                EditorMsg(h, 2160, pos, pos)
        } else if cls = "Edit" {
            row := EditorMsg(h, 0xC9, -1)
            pos := EditorMsg(h, 0xBB, row)
            if skipIndent && !(WinGetStyle(h) & 0x20) {
                size := Min(65535, EditorMsg(h, 0xC1, pos))
                if size {
                    buf := Buffer(2 * (size + 1), 0)
                    NumPut("UShort", size, buf)
                    n := EditorMsg(h, 0xC4, row, buf.Ptr)
                    RegExMatch(StrGet(buf.Ptr, n, "UTF-16"), "^[ \t]*", &indent)
                    pos += indent.Len
                }
            }
            EditorMsg(h, 0xB1, pos, pos)
            EditorMsg(h, 0xB7)
        } else
            SendEvent(skipIndent ? "{End}{Home}" : "{Home}")
    }
}

EditWordStop(h, row, pos, limit, atEnd) {
    ; EM_GETLINE reads only this row. Offsets in Edit controls count UTF-16 units.
    base := EditorMsg(h, 0xBB, row)
    size := limit - base
    if size > 65535 || size < 1
        return pos
    buf := Buffer((size + 1) * 2, 0)
    NumPut("UShort", size, buf)
    if EditorMsg(h, 0xC4, row, buf.Ptr) != size
        return pos
    tail := StrGet(buf.Ptr + 2 * (pos - base), limit - pos, "UTF-16")
    RegExMatch(tail, atEnd ? "(*UCP)^\s*(?:\w+|[^\w\s]+)?" : "(*UCP)^(?:\w+|[^\w\s]+)?\s*", &part)
    return pos + part.Len
}

CutForward(word, copyOnly := false, atEnd := false) {
    global lineSeq
    try {
        win := WinExist("A")
        h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        cls := WinGetClass(h)
        sci := cls = "Scintilla"
        if !sci && cls != "Edit"
            return CutByKeys(word, copyOnly, atEnd)
        if sci {
            pos := EditorMsg(h, 2008)
            if EditorMsg(h, 2009) != pos || (!copyOnly && EditorMsg(h, 2140))
                return
            row := EditorMsg(h, 2166, pos)
        } else {
            a := Buffer(4), b := Buffer(4)
            EditorMsg(h, 0xB0, a.Ptr, b.Ptr)
            pos := NumGet(a, 0, "UInt")
            if pos != NumGet(b, 0, "UInt") || (WinGetStyle(h) & (copyOnly ? 0x20 : 0x820))
                return
            row := EditorMsg(h, 0xC9, pos)
        }
        limit := LineEnd({hwnd:h, cls:cls}, row)
        if pos >= limit
            return
        stop := limit
        if word && sci {
            EditorMsg(h, atEnd ? 2442 : 2311) ; SCI_WORDRIGHTENDEXTEND / SCI_WORDRIGHTEXTEND
            stop := Min(limit, EditorMsg(h, 2008))
        } else if word
            stop := EditWordStop(h, row, pos, limit, atEnd)
        if stop <= pos || stop > limit || win != WinExist("A") || EditorTarget(win) != h
            return
        EditorMsg(h, sci ? 2160 : 0xB1, pos, stop)
        if RangeMatches({hwnd:h, cls:cls, start:pos, stop:stop}) {
            lineSeq := -1
            if copyOnly {
                EditorMsg(h, sci ? 2178 : 0x301)
                EditorMsg(h, sci ? 2160 : 0xB1, pos, pos)
            } else
                EditorMsg(h, sci ? 2177 : 0x300) ; SCI_CUT / WM_CUT
        }
    } catch {
        ShowTip("Cannot determine deletion range")
        SetTimer(HideTip, -1000)
    }
}

CutByKeys(word, copyOnly := false, atEnd := false) {
    global lineSeq
    target := FocusId()
    if !target
        return
    before := ClipSeq()
    codeWord := word && copyOnly && IsCodeWindow(WinExist("A"))
    if codeWord {
        ; F10 and F11 only apply to a real selection, including at EOF.
        SendEvent(atEnd ? "^!+{F12}" : "^!+{F1}")
        if target != FocusId() || mode != "NORMAL"
            return
        SendEvent("^!+{F10}^!+{F11}")
    } else
        SendEvent((word ? "^+{Right}" : "+{End}") "^c")
    Loop 20 {
        Sleep(10)
        if ClipSeq() != before
            break
    }
    if ClipSeq() = before || target != FocusId() || mode != "NORMAL"
        return
    selected := A_Clipboard
    if copyOnly {
        lineSeq := -1
        if !codeWord && selected != ""
            SendEvent("{Left}")
        if atEnd && !codeWord && RTrim(selected, " `t") != ""
            A_Clipboard := RTrim(selected, " `t")
        return
    }
    if selected = "" || RegExMatch(selected, "[\r\n]")
        return
    lineSeq := -1
    SendEvent("^x")
}

ClipSeq() => DllCall("GetClipboardSequenceNumber", "UInt")

StartInsert(motion) {
    SendEvent(motion)
    SetMode("INSERT")
}

; Paste a line break instead of sending Enter in messaging apps.
OpenLine(above) {
    global lineSeq
    target := FocusId()
    if !target
        return
    try {
        before := ClipSeq()
        saved := ClipboardAll()
        if before != ClipSeq() || target != FocusId() || mode != "NORMAL"
            return
        A_Clipboard := "`r`n"
        temp := ClipSeq()
        try {
            if target != FocusId() || temp != ClipSeq() || mode != "NORMAL"
                return
            StartInsert(above ? "{Home}^v{Left}" : "{End}^v")
            Sleep(180)
        } finally {
            if ClipSeq() = temp {
                A_Clipboard := saved
                if lineSeq = before
                    lineSeq := ClipSeq()
            }
        }
    } catch {
        ShowTip("Clipboard busy")
        SetTimer(HideTip, -1000)
    }
}

LineCommand(key) {
    global lineSeq
    lineSeq := -1
    target := FocusId()
    if !target
        return
    try {
        h := ControlGetFocus("A")
        if h && WinGetClass(h) = "Scintilla" && WinGetProcessName(h) = "notepad++.exe" {
            ; Home/End follow display rows and smart indentation. Use document offsets.
            if (key = "d" && EditorMsg(h, 2140)) || EditorMsg(h, 2570) != 1
                return
            r := NewRange(h)
            if target != FocusId() || mode != "NORMAL"
                return
            SelectRows(r, 0)
            if target != FocusId() || mode != "NORMAL" || !RangeMatches(r)
                return
            if r.start = r.stop
                return
            before := ClipSeq()
            EditorMsg(h, key = "d" ? 2177 : 2178) ; SCI_CUT / SCI_COPY
            if key = "y" && RangeMatches(r)
                EditorMsg(h, 2160, r.start, r.start)
            if ClipSeq() != before && DllCall("IsClipboardFormatAvailable", "UInt", 13)
                lineSeq := ClipSeq()
            return
        }
    } catch {
        return Notice("Line command unavailable")
    }
    code := UseCodeLineCommands()
    if target != FocusId() || mode != "NORMAL"
        return
    before := ClipSeq()
    if code {
        ; VS Code selects a document line even when it spans several display rows.
        SendEvent(key = "d" ? "^!+{F5}" : "^!+{F4}")
    } else {
        SendEvent("{End}{Home}{Home}+{End}+{Right}" (key = "d" ? "^x" : "^c"))
    }
    Loop 30 {
        Sleep(10)
        if (target != FocusId())
            return
        if (ClipSeq() != before && DllCall("IsClipboardFormatAvailable", "UInt", 13)) {
            lineSeq := ClipSeq()
            break
        }
    }
    if (!code && key = "y" && lineSeq != -1)
        SendEvent("{Left}")
}

Paste(above := false) {
    global lineSeq
    if (lineSeq = ClipSeq()) {
        target := FocusId()
        try {
            saved := ClipboardAll()
            line := A_Clipboard
            if (lineSeq = ClipSeq() && line != "" && target != "" && target = FocusId()) {
                ; Paste the newline as text so Enter cannot submit a chat message.
                body := RegExReplace(line, "\r?\n\z")
                A_Clipboard := above ? body "`r`n" : "`r`n" body
                pastedSeq := ClipSeq()
                try {
                    Sleep(25)
                    code := UseCodeLineCommands()
                    if (target = FocusId() && pastedSeq = ClipSeq() && mode = "NORMAL") {
                        if code
                            SendEvent(above ? "^!+{F2}" : "^!+{F3}")
                        else if above {
                            GoLineStart(false)
                            SendEvent("^v")
                        } else
                            SendEvent("{End}^v")
                    }
                    Sleep(180)
                } finally {
                    if (ClipSeq() = pastedSeq) {
                        A_Clipboard := saved
                        lineSeq := ClipSeq()
                    }
                }
            }
        }
        return
    }
    SendEvent("^v")
}

#Include Commands.ahk
UseCodeLineCommands() {
    if !IsCodeWindow(WinExist("A"))
        return false
    ; Use plain editing keys only in a confirmed composer. Otherwise let
    ; VS Code's editorTextFocus condition guard terminals and other panels.
    try {
        if FocusedTextElement(&composer, &monaco) && composer
            return false
    }
    return true
}
