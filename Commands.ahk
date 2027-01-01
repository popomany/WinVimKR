Notice(msg) {
    ShowTip(msg)
    SetTimer(HideTip, -1200)
}

HasDigits() {
    return RegExMatch(pending, "^[1-9][0-9]*$") && pendingTarget != "" && pendingTarget = FocusId()
        && A_TickCount - pendingTime < motionTimeout && A_PriorHotkey = motionKey
}

CollectLine(digit) {
    global pending, pendingTime, pendingTarget, motionKey
    if mode != "NORMAL"
        return IgnoreKey()
    more := HasDigits()
    if !more && digit = "0" && keys["0"]
        return GoLineStart(false)
    if !keys["numberG"] || (!more && digit = "0")
        return IgnoreKey()
    pending := more ? pending digit : digit
    motionKey := A_ThisHotkey
    pendingTime := A_TickCount
    pendingTarget := FocusId()
    if StrLen(pending) > 8 {
        pending := ""
        return
    }
    ShowTip(pending "G")
    SetTimer(HideTip, -motionTimeout)
}

JumpToLine() {
    global pending
    lineNo := HasDigits() ? Integer(pending) : 0
    pending := ""
    HideTip()
    if !lineNo
        return SendEvent("^{End}")
    try {
        win := WinExist("A")
        if IsCodeWindow(win) {
            ; Keep the ':' prefix in Go to Line. Never select all editor text.
            SendEvent("^g")
            Sleep(180)
            if mode = "NORMAL" && win = WinExist("A")
                SendEvent(lineNo "{Enter}")
            return
        }
        h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        cls := WinGetClass(h)
        if cls = "Scintilla" {
            row := Min(lineNo, EditorMsg(h, 2154)) - 1
            EditorMsg(h, 2025, EditorMsg(h, 2128, row))
        } else if cls = "Edit" {
            row := Min(lineNo, EditorMsg(h, 0xBA)) - 1
            pos := EditorMsg(h, 0xBB, row)
            EditorMsg(h, 0xB1, pos, pos)
            EditorMsg(h, 0xB7)
        } else if lineNo <= 500 {
            SendEvent("^{Home}" (lineNo > 1 ? "{Down " (lineNo-1) "}{Home}" : ""))
        } else
            Notice("Go to line unavailable")
    }
}

ViewMotion(key) {
    try {
        win := WinExist("A"), h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        cls := WinGetClass(h)
        if cls = "Scintilla" {
            top := EditorMsg(h, 2152)
            rows := Max(1, EditorMsg(h, 2370))
            if key = "zz" {
                row := EditorMsg(h, 2166, EditorMsg(h, 2008))
                display := EditorMsg(h, 2220, row)
                EditorMsg(h, 2613, Max(0, display - rows // 2))
                return
            }
            offset := key = "H" ? 0 : (key = "M" ? rows // 2 : rows - 1)
            row := Min(EditorMsg(h, 2154)-1, EditorMsg(h, 2221, top+offset))
            EditorMsg(h, 2025, EditorMsg(h, 2128, Max(0,row)))
        } else if cls = "Edit" {
            top := EditorMsg(h, 0xCE)
            WinGetClientPos(,,, &height, h)
            p0 := EditorMsg(h, 0xD6, EditorMsg(h, 0xBB, top))
            p1 := EditorMsg(h, 0xD6, EditorMsg(h, 0xBB, top+1))
            step := (p1 >> 16) - (p0 >> 16)
            if step <= 0 || step > height
                return
            rows := Max(1, height // step)
            if key = "zz"
                return ScrollEdit(h, EditorMsg(h, 0xC9, -1) - top - rows // 2)
            offset := key = "H" ? 0 : (key = "M" ? rows // 2 : rows - 1)
            pos := EditorMsg(h, 0xBB, Min(EditorMsg(h, 0xBA)-1, top+offset))
            EditorMsg(h, 0xB1, pos, pos)
        } else
            Notice("Viewport unavailable in this editor")
    }
}

IndentKey(right) {
    global pending, pendingTime, pendingTarget
    key := right ? ">" : "<"
    if (mode != "NORMAL" && mode != "VISUAL LINE") || !keys[key key]
        return IgnoreKey()
    focus := FocusId()
    if pending = key && pendingTarget = focus && focus != "" && A_PriorHotkey = A_ThisHotkey
        && A_TickCount - pendingTime < motionTimeout {
        pending := ""
        HideTip()
        ShiftIndent(right)
    } else {
        pending := key
        pendingTime := A_TickCount
        pendingTarget := focus
        ShowTip(key)
        SetTimer(HideTip, -motionTimeout)
    }
    KeyWait(right ? "SC034" : "SC033")
}

ShiftIndent(right) {
    try {
        win := WinExist("A")
        rows := mode = "VISUAL LINE" ? visual : 0
        if rows && (!SameEditor() || !RangeMatches(rows))
            return Notice("Selection changed")
        if IsCodeWindow(win) {
            ; VS Code applies this command to the existing selection.
            SendEvent(right ? "^{SC01B}" : "^{SC01A}")
            return
        }
        h := EditorTarget(win)
        if !h || win != WinExist("A") || (rows && h != rows.hwnd)
            return
        cls := WinGetClass(h)
        if cls = "Scintilla" {
            if EditorMsg(h, 2140)
                return Notice("Read-only")
            ; The selection stop can be column zero of the following line.
            first := rows ? Min(rows.anchor, rows.row) : EditorMsg(h, 2166, EditorMsg(h, 2008))
            last := rows ? Max(rows.anchor, rows.row) : first
            step := EditorMsg(h, 2123)
            if !step
                step := EditorMsg(h, 2121)
            EditorMsg(h, 2078) ; SCI_BEGINUNDOACTION
            try {
                Loop last - first + 1 {
                    row := first + A_Index - 1
                    if rows && EditorMsg(h, 2167, row) = EditorMsg(h, 2136, row)
                        continue
                    oldIndent := EditorMsg(h, 2127, row)
                    EditorMsg(h, 2126, row, Max(0, oldIndent + (right ? step : -step)))
                }
            } finally {
                EditorMsg(h, 2079)
            }
            if rows
                SelectRows(rows, 0)
            else
                EditorMsg(h, 2025, EditorMsg(h, 2128, first))
        } else if cls = "Edit" {
            if rows
                return ShiftEditRows(rows, right)
            row := EditorMsg(h, 0xC9, -1)
            pos := EditorMsg(h, 0xBB, row)
            text := ReadEditRow(h, row)
            RegExMatch(text, "^(?:\t| {1,4})", &prefix)
            if !right && !prefix
                return
            EditorMsg(h, 0xB1, pos, right ? pos : pos + prefix.Len)
            ControlEdit(h, right ? "    " : "")
        } else
            Notice("Indent unavailable in this editor")
    } catch {
        Notice("Indent unavailable")
    }
}

ShiftEditRows(r, right) {
    h := r.hwnd
    if WinGetStyle(h) & 0x820
        return
    text := EditGetSelectedText(h)
    if StrLen(text) != r.stop - r.start
        return Notice("Selection changed")
    updated := right ? RegExReplace(text, "m)^(?=[^\r\n])", "    ")
        : RegExReplace(text, "m)^(?:\t| {1,4})")
    if updated == text || !SameEditor() || !RangeMatches(r)
        return
    if EditorMsg(h, 0xE) + StrLen(updated) - StrLen(text) > EditorMsg(h, 0xD5)
        return Notice("Editor text limit")
    ControlEdit(h, updated)
    SelectRows(r, 0)
}

ReadEditRow(h, row) {
    if WinGetStyle(h) & 0x20
        throw Error("Password field")
    buf := Buffer(131072, 0)
    NumPut("UShort", 65535, buf)
    n := EditorMsg(h, 0xC4, row, buf.Ptr)
    return n ? StrGet(buf.Ptr, n, "UTF-16") : ""
}

ControlEdit(h, text) {
    SendMessage(0xC2, 1, StrPtr(text),, "ahk_id " h,,,, 200)
}

; Standard Edit treats whitespace as part of the preceding word for Ctrl+Right.
WordStart(key) {
    IgnoreKey()
    try {
        win := WinExist("A")
        h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        if IsCodeWindow(win)
            return SendEvent(key = "w" ? "^!+{F9}" : "^!+{F7}")
        if WinGetClass(h) != "Edit" || (WinGetStyle(h) & 0x20)
            return SendEvent(key = "w" ? "^{Right}" : "^{Left}")
        p := Buffer(4)
        EditorMsg(h, 0xB0, p.Ptr, 0)
        current := NumGet(p, 0, "UInt")
        row := EditorMsg(h, 0xC9, current)
        rows := EditorMsg(h, 0xBA)
        step := key = "w" ? 1 : -1
        while row >= 0 && row < rows {
            base := EditorMsg(h, 0xBB, row)
            text := ReadEditRow(h, row)
            offset := 1
            while RegExMatch(text, "(*UCP)\w+|[^\s\w]+", &part, offset) {
                start := base + part.Pos - 1
                if step = 1 && start > current {
                    dest := start
                    break
                }
                if step = -1 {
                    if start >= current
                        break
                    dest := start
                }
                offset := part.Pos + part.Len
            }
            if IsSet(dest)
                break
            row += step
        }
        if !IsSet(dest)
            dest := step = 1 ? EditorMsg(h, 0xE) : 0
        if win = WinExist("A") && h = EditorTarget(win) {
            EditorMsg(h, 0xB1, dest, dest)
            EditorMsg(h, 0xB7)
        }
    } catch {
        Notice("Word movement unavailable")
    }
}

EditorCommand(key) {
    IgnoreKey()
    try {
        win := WinExist("A"), h := EditorTarget(win)
        if !h || win != WinExist("A")
            return
        cls := WinGetClass(h)
        if cls = "Scintilla" {
            pos := EditorMsg(h, 2008), row := EditorMsg(h, 2166, pos)
            limit := EditorMsg(h, 2136, row)
            if key = "e" {
                EditorMsg(h, 2441) ; SCI_WORDRIGHTEND already lands after the word.
            } else if key = "%" {
                Loop Min(limit-pos, 4096) {
                    at := pos + A_Index - 1
                    ch := EditorMsg(h, 2007, at)
                    if ch > 0 && ch < 128 && InStr("()[]{}", Chr(ch)) {
                        dest := EditorMsg(h, 2353, at)
                        if dest >= 0 && dest < EditorMsg(h, 2006)
                            EditorMsg(h, 2025, dest)
                        return
                    }
                }
            } else if row+1 < EditorMsg(h,2154) && !EditorMsg(h,2140) {
                next := EditorMsg(h,2128,row+1)
                left := limit > EditorMsg(h,2167,row) ? EditorMsg(h,2007,limit-1) : 32
                gap := left != 32 && left != 9 && next < EditorMsg(h,2136,row+1) && EditorMsg(h,2007,next) != 41
                EditorMsg(h,2078)
                try {
                    EditorMsg(h,2160,limit,next)
                    EditorMsg(h,2180)
                    if gap
                        EditorMsg(h,0x102,32,1)
                    EditorMsg(h,2025,limit)
                } finally {
                    EditorMsg(h,2079)
                }
            }
        } else if cls = "Edit" {
            row := EditorMsg(h,0xC9,-1)
            base := EditorMsg(h,0xBB,row)
            text := ReadEditRow(h,row)
            p := Buffer(4)
            EditorMsg(h,0xB0,p.Ptr,0)
            pos := NumGet(p,0,"UInt") - base
            if key = "J" {
                if row+1 >= EditorMsg(h,0xBA) || StrLen(text) = 65535
                    return
                next := EditorMsg(h,0xBB,row+1)
                if next <= base+StrLen(text)
                    return
                tail := LTrim(ReadEditRow(h,row+1)," `t")
                RegExMatch(ReadEditRow(h,row+1),"^[ `t]*",&indent)
                gap := text != "" && !RegExMatch(text,"\s$") && tail != "" && SubStr(tail,1,1) != ")"
                EditorMsg(h,0xB1,base+StrLen(text),next+indent.Len)
                ControlEdit(h,gap ? " " : "")
                return
            }
            if key = "%" {
                if !RegExMatch(text,"[(){}\[\]]",&found,pos+1)
                    return
                pairs := "()[]{}"
                i := InStr(pairs,found[0])
                dir := Mod(i,2) ? 1 : -1
                close := SubStr(pairs,i+dir,1)
                depth := 1, idx := found.Pos
                Loop 5000 {
                    idx += dir
                    if idx < 1 || idx > StrLen(text) {
                        row += dir
                        if row < 0 || row >= EditorMsg(h,0xBA)
                            return
                        text := ReadEditRow(h,row)
                        idx := dir > 0 ? 0 : StrLen(text)+1
                        continue
                    }
                    ch := SubStr(text,idx,1)
                    depth += ch = found[0] ? 1 : (ch = close ? -1 : 0)
                    if !depth {
                        dest := EditorMsg(h,0xBB,row) + idx - 1
                        break
                    }
                }
            } else {
                Loop 100 {
                    if RegExMatch(text,"(*UCP)\w+|[^\s\w]+",&part,pos+1) {
                        dest := EditorMsg(h,0xBB,row) + part.Pos + part.Len - 1
                        break
                    }
                    if ++row >= EditorMsg(h,0xBA)
                        return
                    text := ReadEditRow(h,row), pos := 0
                }
            }
            if IsSet(dest) {
                EditorMsg(h,0xB1,dest,dest)
                EditorMsg(h,0xB7)
            }
        } else if key = "e"
            SendEvent(IsCodeWindow(win) ? "^!+{F8}" : "^{Right}")
        else if key = "%" && IsCodeWindow(win)
            SendEvent("^+{vkDC}")
        else if key = "J" && IsCodeWindow(win)
            SendEvent("{End}{Delete}{Space}{Left}")
        else
            Notice("Command unavailable in this editor")
    } catch {
        Notice("Editor command unavailable")
    }
}

ReplaceOne() {
    global oneChar
    target := FocusId()
    if !target
        return
    KeyWait("r")
    if mode != "NORMAL" || target != FocusId()
        return
    oneChar := InputHook("L1 I1 T8", "{Esc}{Enter}{Tab}{Backspace}{Delete}{Left}{Right}{Up}{Down}")
    oneChar.KeyOpt("{Esc}{CapsLock}", "V")
    SetMode("ONE")
    oneChar.Start()
    oneChar.Wait()
    text := oneChar.Input
    oneChar := 0
    if mode != "ONE"
        return
    SetMode("NORMAL")
    if text = "" || target != FocusId() || Ord(text) < 32
        return
    ReplaceAtCursor(text, target)
}

ReplaceAtCursor(text, target) {
    try {
        h := EditorTarget(WinExist("A"))
        cls := WinGetClass(h)
        if cls = "Scintilla" {
            pos := EditorMsg(h,2008)
            if pos >= EditorMsg(h,2136,EditorMsg(h,2166,pos)) || EditorMsg(h,2140)
                return
            EditorMsg(h,2160,pos,EditorMsg(h,2418,pos))
        } else if cls = "Edit" {
            start := Buffer(4)
            EditorMsg(h,0xB0,start.Ptr,0)
            pos := NumGet(start,0,"UInt")
            if pos >= LineEnd({hwnd:h,cls:cls},EditorMsg(h,0xC9,pos))
                return
            EditorMsg(h,0xB1,pos,pos+1)
        } else
            SendEvent("+{Right}")
        if target = FocusId() {
            if cls = "Scintilla" {
                EditorMsg(h,0x102,Ord(text),1)
                EditorMsg(h,2025,pos)
                EditorMsg(h,2399) ; SCI_CHOOSECARETX: use the restored column for Up/Down.
            } else if cls = "Edit" {
                ControlEdit(h,text)
                EditorMsg(h,0xB1,pos,pos)
            } else {
                SendEvent("{Text}" text)
                SendEvent("{Left}")
            }
        }
    }
}

BeginOverwrite() {
    global replaceSession
    KeyWait("r")
    try {
        win := WinExist("A"), h := EditorTarget(win)
        if !h || mode != "NORMAL" || win != WinExist("A")
            return
        if WinGetClass(h) = "Scintilla" {
            replaceSession := {h:h, win:win, old:EditorMsg(h,2187)}
            EditorMsg(h,2186,1)
        } else if IsCodeWindow(win) {
            replaceSession := {h:0,win:win}
            SendEvent("{Insert}")
        } else
            return Notice("Replace mode unavailable")
        SetMode("REPLACE")
    }
}

StopOverwrite() {
    global replaceSession
    state := replaceSession
    replaceSession := 0
    if !state
        return
    try {
        if state.h {
            if WinGetClass(state.h) = "Scintilla"
                EditorMsg(state.h,2186,state.old)
        } else if WinExist("A") = state.win
            SendEvent("{Insert}")
    }
}

BeginFind() {
    global searchWindow
    KeyWait("vkBF")
    if mode != "NORMAL"
        return
    target := WinExist("A")
    searchWindow := 0
    pid := WinGetPID(target)
    SetMode("SEARCH")
    SendEvent("^f")
    Sleep(120)
    if mode != "SEARCH"
        return
    searchWindow := WinExist("A")
    if !searchWindow || WinGetPID(searchWindow) != pid {
        searchWindow := 0
        SetMode("NORMAL")
    }
}

SubmitFind() {
    if searchWindow && WinExist("A") = searchWindow {
        SendEvent("{Enter}")
        Sleep(100)
    }
    if mode = "SEARCH"
        SetMode("NORMAL")
}
#HotIf
