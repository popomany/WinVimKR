#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Include DisplayLink.ahk
#Include EditorShared.ahk
if !A_Args.Length
    ExitApp()
ownerPid := Integer(A_Args[1])
owner := DllCall("OpenProcess","UInt",0x100000,"Int",0,"UInt",ownerPid,"Ptr")
if !owner
    ExitApp()
link := MapDisplay(ownerPid,false)
mode := "INSERT"
activeTip := 0
vimMarkEnabled := true
vimMarkHeight := 3
markDpi := DllCall("SetThreadDpiAwarenessContext","Ptr",-4,"Ptr")
badgeCache := Map()
badgeMonitor := 0, badgeDpi := 0
; Keep native caret coordinates independent of the badge's DPI cache.
OnMessage(0x007E, ResetBadgeMonitor) ; WM_DISPLAYCHANGE
OnMessage(0x001A, ResetBadgeMonitor) ; WM_SETTINGCHANGE
OnMessage(0x02E0, ResetBadgeMonitor) ; WM_DPICHANGED
codeDrag := 0, codeAnchor := 0
badgeSettings := A_ScriptDir "\VimMode.ini"
badgePolicy := IniRead(badgeSettings, "Badge", "Policy", "auto")
if !RegExMatch(badgePolicy, "^(always|auto|hidden)$")
    badgePolicy := "auto"
vimMark := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080020", "VimMode Vim indicator")
vimMark.BackColor := "FF8800"
; Layered, mouse-transparent, never activate the overlay.
DllCall("SetLayeredWindowAttributes", "Ptr", vimMark.Hwnd, "UInt", 0, "UChar", 255, "UInt", 2)
DllCall("SetThreadDpiAwarenessContext","Ptr",markDpi,"Ptr")
badgeSuppressed := false
commonIme := -1, imeToggle := 0, imeSample := 0, taskbarIme := 0, imeEpoch := false
fgHook := 0, fgCallback := 0, caretCallback := 0, caretHook := 0, caretPending := false
typingWindow := 0, lastTyping := 0
OnMessage(0x8051, DisplayEvent)
NumPut("UInt",A_ScriptHwnd,link,4)
SetTimer(ReadDisplay, 15)
ReadDisplay()
WatchForeground()
SyncInputLanguage()
SetTimer(SyncInputLanguage, 40)
SetTimer(UpdateIndicators, 50)
SyncVimMark()

ReadDisplay() {
    global mode, vimMarkEnabled, vimMarkHeight, badgeSuppressed, typingWindow, lastTyping
    static lastSeq := 0
    ; WAIT_TIMEOUT means the input process is still running.
    if DllCall("WaitForSingleObject","Ptr",owner,"UInt",0) != 258
        ExitApp()
    state := NumGet(link,0,"UInt")
    mode := modes[state & 255]
    vimMarkEnabled := !!(state & 256)
    vimMarkHeight := state & 512 ? 2 : 3
    badgeSuppressed := !!(state & 1024)
    lastTyping := NumGet(link,8,"UInt")
    typingWindow := NumGet(link,12,"UInt")
    seq := NumGet(link,16,"UInt")
    if seq != lastSeq && !(seq & 1) {
        msg := StrGet(link+20,500,"UTF-16")
        if seq = NumGet(link,16,"UInt") {
            lastSeq := seq
            if msg != ""
                ShowTip(msg)
            else
                HideTip()
        }
    }
}

DisplayEvent(event, tick, *) {
    if A_TickCount-tick > 1000 && event != 5
        return
    switch event {
        case 1: ObserveImeToggle()
        case 2: DragStart()
        case 3: DragEnd()
        case 4: RecordWidthEvent(0,0,false,true)
        case 5: CycleBadge()
    }
}

DragStart() {
    global codeDrag
    codeDrag := 0
    try {
        current := WinExist("A")
        if current && IsCodeWindow(current)
            codeDrag := {win:current}
    }
    ObserveTaskbarIme()
}
DragEnd() {
    if codeDrag && codeDrag.win = WinExist("A") {
        ReadDragPoint(codeDrag)
        codeDrag.released := A_TickCount
        SetTimer(RefreshCaret,-1)
    }
}

CycleBadge() {
    global badgePolicy
    badgePolicy := badgePolicy = "always" ? "auto" : (badgePolicy = "auto" ? "hidden" : "always")
    label := badgePolicy = "always" ? "항상 보임" : (badgePolicy = "auto" ? "자동 사라짐" : "항상 안 보임")
    try IniWrite(badgePolicy, badgeSettings, "Badge", "Policy")
    catch
        label .= " (저장 실패)"
    UpdateIndicators()
    ShowTip(label)
    SetTimer(HideTip, -700)
}
; Target the Korean IME of the focused control, including child windows.
KoreanIme(&lang := 0, &focus := 0) {
    lang := 0
    info := Buffer(8 + 6*A_PtrSize + 16, 0)
    NumPut("UInt", info.Size, info)
    if !DllCall("GetGUIThreadInfo", "UInt", 0, "Ptr", info)
        return 0
    focus := NumGet(info, 8 + A_PtrSize, "Ptr")
    if !focus
        return 0
    return ImeForFocus(focus, &lang)
}

ImeForFocus(focus, &lang) {
    tid := DllCall("GetWindowThreadProcessId", "Ptr", focus, "Ptr", 0, "UInt")
    lang := DllCall("GetKeyboardLayout", "UInt", tid, "Ptr") & 0xFFFF
    if lang != 0x0412
        return 0
    return DllCall("imm32\ImmGetDefaultIMEWnd", "Ptr", focus, "Ptr")
}

ImeMessage(hwnd, command, value := 0) {
    ok := DllCall("SendMessageTimeoutW", "Ptr", hwnd, "UInt", 0x283,
        "Ptr", command, "Ptr", value, "UInt", 2, "UInt", 25, "Ptr*", &result := 0)
    return ok ? result : -1
}

ReadInputState(hwnd, &flags := -1) {
    ; The IME can stay open while the conversion mode is alphanumeric.
    opened := ImeMessage(hwnd, 5)
    if opened < 0
        return -1
    flags := ImeMessage(hwnd, 1)
    return opened = 0 ? 0 : (flags < 0 ? -1 : (flags & 1))
}

ApplyInputState(hwnd, wanted) {
    if wanted && ImeMessage(hwnd, 5) = 0
        ImeMessage(hwnd, 6, 1)
    flags := ImeMessage(hwnd, 1)
    if flags >= 0 && (flags & 0x09) != wanted
        ImeMessage(hwnd, 2, (flags & ~0x09) | wanted)
}

; React to window switches immediately. The timer also covers late focus changes.
WatchForeground() {
    global fgCallback, fgHook, caretCallback, caretHook
    caretCallback := CallbackCreate(CaretMoved, "", 7)
    caretHook := DllCall("SetWinEventHook", "UInt",0x800B, "UInt",0x800B, "Ptr",0, "Ptr",caretCallback,
        "UInt",0, "UInt",0, "UInt",2, "Ptr")
    fgCallback := CallbackCreate(ImeForeground, "", 7)
    fgHook := DllCall("SetWinEventHook", "UInt",3, "UInt",3, "Ptr",0, "Ptr",fgCallback,
        "UInt",0, "UInt",0, "UInt",2, "Ptr")
}

ImeForeground(hook, event, win, objectId, childId, tid, tick) {
    global imeSample, imeEpoch
    global codeAnchor, codeDrag
    codeAnchor := 0, codeDrag := 0
    imeEpoch := true
    imeSample := 0
    HideIndicators()
    SetTimer(RefreshImeWindow, -1)
}

RefreshImeWindow() {
    SyncInputLanguage()
    UpdateIndicators(true)
}

; Only an explicit toggle changes the shared choice once it is initialized.
ObserveImeToggle() {
    global commonIme, imeToggle, typingWindow, imeSample, taskbarIme
    taskbarIme := 0
    typingWindow := 0
    hwnd := KoreanIme()
    if !hwnd
        return
    prior := commonIme < 0 ? ReadInputState(hwnd) : commonIme
    if prior >= 0
        commonIme := 1 - prior
    imeToggle := A_TickCount + 65
    imeSample := 0
    SetTimer(RefreshImeWindow, -75)
}

ObserveTaskbarIme() {
    global taskbarIme
    try {
        MouseGetPos(,, &under)
        if under && RegExMatch(WinGetClass(under),"^Shell_(Secondary)?TrayWnd$") {
            hwnd := KoreanIme()
            if hwnd && ReadInputState(hwnd) = commonIme
                taskbarIme := {win:WinExist("A"), hwnd:hwnd, until:A_TickCount+500}
        }
    }
}

SyncInputLanguage() {
    global commonIme, imeToggle, imeSample, taskbarIme, imeEpoch
    static lastContext := "", tries := 0, nextTry := 0, contextSince := 0, toggleSince := 0, seenWidth := false
    win := WinExist("A")
    hwnd := KoreanIme(&lang, &focus)
    if !win || !hwnd || !focus {
        imeSample := 0
        lastContext := ""
        return
    }
    ctx := win ":" focus ":" hwnd
    if lastContext != ctx || imeEpoch {
        lastContext := ctx
        contextSince := A_TickCount
        seenWidth := false
        imeEpoch := false
        tries := 0, nextTry := 0
        imeSample := 0
    }
    if imeToggle {
        if A_TickCount < imeToggle
            return
        imeToggle := 0
        toggleSince := A_TickCount
        tries := 0, nextTry := 0
    }
    actual := ReadInputState(hwnd, &flags)
    if actual < 0 || imeToggle || !CurrentImeContext(win,focus,hwnd) {
        imeSample := 0
        return
    }
    ; Korean IME full-width is independent of Hangul/English. Keep other flags.
    static widthWindow := 0, widthRetry := 0
    if flags >= 0 && (flags & 0x08) {
        if widthWindow != hwnd || A_TickCount >= widthRetry {
            firstSeen := !seenWidth
            seenWidth := true
            widthWindow := hwnd, widthRetry := A_TickCount + 500
            ImeMessage(hwnd, 2, flags & ~0x08)
            actual := ReadInputState(hwnd, &flags)
            if flags >= 0 && !(flags & 0x08)
                widthRetry := 0, seenWidth := false
            if actual < 0 || imeToggle || !CurrentImeContext(win,focus,hwnd) {
                imeSample := 0
                return
            }
            if firstSeen || !widthRetry
                RecordWidthEvent(contextSince, toggleSince, widthRetry = 0)
        }
    } else if flags >= 0
        widthRetry := 0, seenWidth := false
    if taskbarIme {
        if A_TickCount > taskbarIme.until || taskbarIme.win != win || taskbarIme.hwnd != hwnd
            taskbarIme := 0
        else if actual != commonIme {
            commonIme := actual
            taskbarIme := 0
        }
    }
    if commonIme < 0
        commonIme := actual
    if actual != commonIme && tries < 5 && A_TickCount >= nextTry {
        tries += 1
        nextTry := A_TickCount + 60 * tries
        ApplyInputState(hwnd, commonIme)
        actual := ReadInputState(hwnd)
    }
    if actual < 0 || imeToggle || !CurrentImeContext(win,focus,hwnd) {
        imeSample := 0
        return
    }
    if actual = commonIme
        tries := 0, nextTry := 0
    ; Never display the requested value without a successful read-back.
    imeSample := {win:win, focus:focus, hwnd:hwnd, state:actual}
}

; Keep only the last detection. No keys, text, window titles or program names.
RecordWidthEvent(contextSince, toggleSince, restored, blocked := false) {
    static blockedAt := 0
    now := A_TickCount
    if blocked {
        blockedAt := now
        return
    }
    note := "focusWithin1s=" (now-contextSince <= 1000)
        . " hangulToggleWithin1s=" (toggleSince && now-toggleSince <= 1000)
        . " blockedAltEqualsWithin1s=" (blockedAt && now-blockedAt <= 1000)
        . " restored=" restored
    try IniWrite(note, A_ScriptDir "\VimMode.ini", "Diagnostics", "LastFullWidth")
}

CurrentImeContext(win, focus, hwnd) {
    return WinExist("A") = win && KoreanIme(&lang, &nowFocus) = hwnd && nowFocus = focus
}

InputLabel(focus := 0) {
    sample := imeSample
    ; The indicator loop just validated this control after fetching the caret.
    hwnd := focus ? ImeForFocus(focus, &lang) : KoreanIme(&lang, &focus)
    if !hwnd
        return (lang & 0x3FF) = 9 ? "Aa" : ""
    if !sample || sample.hwnd != hwnd || sample.focus != focus || sample.win != WinExist("A")
        return ""
    return sample.state ? "한" : "Aa"
}


SyncVimMark(label?) {
    static lastColor := ""
    if !vimMarkEnabled {
        vimMark.Hide()
        return false
    }
    if mode = "INSERT" {
        if !IsSet(label)
            label := InputLabel()
        if label = "" {
            vimMark.Hide()
            return false
        }
        color := label = "한" ? "CD2E3A" : "40BFFF"
    } else
        color := "FF8800"
    if color != lastColor {
        vimMark.BackColor := color
        lastColor := color
    }
    return true
}

; Scintilla marks tentative IME text with indicators 32..35. Only adjust
; the displayed position when the caret is still on a Korean composition.
NppMarkPosition(h, pos) {
    if !InStr("|INSERT|BLOCK INSERT|REPLACE|", "|" mode "|")
        return pos
    tid := DllCall("GetWindowThreadProcessId", "Ptr", h, "Ptr", 0, "UInt")
    if (DllCall("GetKeyboardLayout", "UInt", tid, "Ptr") & 0xFFFF) != 0x0412
        return pos
    if WinGetProcessName(h) != "notepad++.exe"
        return pos
    Loop 4 {
        if EditorMsg(h, 2507, 31 + A_Index, pos) ; SCI_INDICATORVALUEAT
            return EditorMsg(h, 2418, pos) ; SCI_POSITIONAFTER, including multibyte text
    }
    return pos
}

MarkScintillaCaret(h, &x, &y, &height) {
    ; Scintilla reports client offsets in the editor's own DPI units.
    pos := NppMarkPosition(h, EditorMsg(h, 2008))
    cx := EditorMsg(h, 2164, 0, pos)
    cy := EditorMsg(h, 2165, 0, pos)
    line := EditorMsg(h, 2279, EditorMsg(h, 2166, pos))
    if cx < 0 || cy < 0 || line < 1
        return false
    origin := Buffer(8, 0)
    if !DllCall("ClientToScreen", "Ptr", h, "Ptr", origin)
        return false
    dpi := DllCall("GetDpiForWindow", "Ptr", h, "UInt")
    mon := DllCall("MonitorFromWindow", "Ptr", h, "UInt", 2, "Ptr")
    if !dpi || DllCall("shcore\GetDpiForMonitor", "Ptr", mon, "Int", 0, "UInt*", &dx := 0, "UInt*", &dy := 0)
        return false
    sx := Round(cx * dx / dpi)
    sy := Round(cy * dy / dpi)
    height := Round((cy + line) * dy / dpi) - sy
    area := Buffer(16)
    if !DllCall("GetClientRect", "Ptr", h, "Ptr", area)
        return false
    if sx >= NumGet(area, 8, "Int") || sy + height > NumGet(area, 12, "Int")
        return false
    x := NumGet(origin, 0, "Int") + sx
    y := NumGet(origin, 4, "Int") + sy
    return true
}

PlaceVimMark(x, y) {
    static rect := Buffer(16)
    if !vimMarkEnabled
        return
    ; Use the last pixel of the text row to choose the caret monitor.
    mon := DllCall("MonitorFromPoint","Int64",((y-1)<<32) | (x & 0xffffffff),"UInt",2,"Ptr")
    width := Max(1, Round(8 * IndicatorDpi(mon) / 96) - 1)
    ; Check the real rectangle: Windows can move a window during a DPI change.
    hwnd := vimMark.Hwnd
    if DllCall("IsWindowVisible", "Ptr", hwnd)
        && DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rect)
        && NumGet(rect,0,"Int") = x && NumGet(rect,4,"Int") = y
        && NumGet(rect,8,"Int") = x+width && NumGet(rect,12,"Int") = y+vimMarkHeight
        return
    DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", -1, "Int", x, "Int", y,
        "Int", width, "Int", vimMarkHeight, "UInt", 0x50)
}

HideIndicators() {
    if DllCall("IsWindowVisible", "Ptr", vimMark.Hwnd)
        vimMark.Hide()
    for _, panel in badgeCache
        if DllCall("IsWindowVisible", "Ptr", panel.Hwnd)
            panel.Hide()
}

; Queue one refresh for a burst of EVENT_OBJECT_LOCATIONCHANGE notifications.
CaretMoved(hook, event, hwnd, objectId, childId, tid, tick) {
    global caretPending
    if (objectId & 0xFFFFFFFF) != 0xFFFFFFF8 || !hwnd || caretPending
        return
    if DllCall("GetAncestor", "Ptr",hwnd, "UInt",2, "Ptr") != WinExist("A")
        return
    caretPending := true
    SetTimer(RefreshCaret, -1)
}

RefreshCaret() {
    global caretPending
    caretPending := false
    UpdateIndicators(true)
}

ValidCaret(win, x, y, height) {
    if height < vimMarkHeight || !TipInWindow(win, x, y+height-1)
        return false
    pt := ((y+height//2) << 32) | (x & 0xFFFFFFFF)
    hit := DllCall("WindowFromPoint", "Int64",pt, "Ptr")
    return hit && DllCall("GetAncestor", "Ptr",hit, "UInt",2, "Ptr") = win
}

; Query the focused control first. Chromium may expose OBJID_CARET on the root.
AccessibleCaret(win, h, &x, &y, &height) {
    static iid := Buffer(16,0)
    static init := DllCall("ole32\CLSIDFromString", "WStr","{618736E0-3C3D-11CF-810C-00AA00389B71}", "Ptr",iid)
    if init
        return false
    for target in (h = win ? [h] : [h,win]) {
        try {
            if DllCall("oleacc\AccessibleObjectFromWindow", "Ptr",target, "UInt",0xFFFFFFF8,
                "Ptr",iid, "Ptr*",&p := 0, "Int") != 0 || !p
                continue
            obj := ComValue(9,p,1)
            if obj.accState(0) & 0x18000 ; invisible or offscreen
                continue
            rect := Buffer(16,0)
            obj.accLocation(ComValue(0x4003,rect.Ptr), ComValue(0x4003,rect.Ptr+4),
                ComValue(0x4003,rect.Ptr+8), ComValue(0x4003,rect.Ptr+12), 0)
            x := NumGet(rect,0,"Int"), y := NumGet(rect,4,"Int")
            width := NumGet(rect,8,"Int"), height := NumGet(rect,12,"Int")
            if width >= 0 && width <= height && ValidCaret(win,x,y,height)
                return true
        }
    }
    return false
}

FindIndicatorCaret(win, h, info, &x, &y, &height, &selected) {
    selected := false
    if WinGetClass(h) = "Scintilla"
        return MarkScintillaCaret(h,&x,&y,&height) && ValidCaret(win,x,y,height)
    caret := NumGet(info, 8 + 5*A_PtrSize, "Ptr")
    offset := 8 + 6*A_PtrSize
    height := NumGet(info, offset+12, "Int") - NumGet(info, offset+4, "Int")
    if caret && height > 1 && DllCall("ClientToScreen", "Ptr",caret, "Ptr",info.Ptr+offset) {
        x := NumGet(info,offset,"Int"), y := NumGet(info,offset+4,"Int")
        if ValidCaret(win,x,y,height)
            return true
    }
    ; Browser contenteditable fields may expose only an MSAA caret.
    ; Monaco's MSAA rectangle may span the whole selection, so prefer UIA there.
    global codeDrag
    codeWindow := IsCodeWindow(win)
    if !codeWindow && AccessibleCaret(win,h,&x,&y,&height)
        return true
    found := false
    try found := AutomationCaret(&x,&y,&height,&row,&selected)
    if !selected && codeDrag && codeDrag.win = win && codeDrag.HasOwnProp("released")
        && A_TickCount-codeDrag.released > 150
        codeDrag := 0
    if found && ValidCaret(win,x,y,height)
        return true
    ; Never use a selection block as the fallback for an unresolved endpoint.
    return codeWindow && !selected && AccessibleCaret(win,h,&x,&y,&height) && height < 80
}

UpdateIndicators(force := false) {
    global codeAnchor
    static busy := false, lastWin := 0, lastFocus := 0, retryAt := 0
    if busy
        return
    busy := true
    dpi := DllCall("SetThreadDpiAwarenessContext", "Ptr",-4, "Ptr")
    try {
        win := WinExist("A")
        info := Buffer(8 + 6*A_PtrSize + 16, 0)
        NumPut("UInt",info.Size,info)
        if !win || !DllCall("GetGUIThreadInfo", "UInt",0, "Ptr",info)
            return HideIndicators()
        h := NumGet(info,8+A_PtrSize,"Ptr")
        if !h || (NumGet(info,4,"UInt") & 0x1E)
            return HideIndicators()
        if !force && win=lastWin && h=lastFocus && A_TickCount < retryAt
            return
        lastWin := win, lastFocus := h, retryAt := A_TickCount+150
        if codeAnchor && codeAnchor.focus != h
            codeAnchor := 0
        if !FindIndicatorCaret(win,h,info,&x,&y,&height,&selected) || !BrowserCaretVisible(win,x,y,height)
            return HideIndicators()
        ; An accessibility provider can return after focus has already changed.
        if WinExist("A") != win || !DllCall("GetGUIThreadInfo", "UInt",0, "Ptr",info)
            || NumGet(info,8+A_PtrSize,"Ptr") != h
            return HideIndicators()
        retryAt := 0
        if !selected
            codeAnchor := IsCodeWindow(win) ? {win:win, focus:h, x:x, bottom:y+height} : 0
        ; Both indicators use the same verified input sample.
        label := InputLabel(h)
        if SyncVimMark(label)
            PlaceVimMark(x,y+height)
        UpdateInputBadge(win,{x:x,y:y,bottom:y+height},label)
    } catch {
        HideIndicators()
    } finally {
        DllCall("SetThreadDpiAwarenessContext", "Ptr",dpi, "Ptr")
        busy := false
    }
}

; Draw once per DPI. Measure the stroke perpendicular to the two diagonals.
; Nearest odd height for a 4:3 badge, with one more blue row than red.
BadgeHeight(w) => 2 * Floor(3 * w / 8) + 1

CreateNormalBadge(dpi) {
    panel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080020", "VimMode Normal")
    w := panel.bw := Round(22*dpi/96)
    h := panel.bh := BadgeHeight(w)
    pixels := Buffer(4*w*h, 0)
    dx := w-1, dy := h-1
    ; Join opposite corners just inside the one-pixel border.
    sx := dx-2, sy := dy-2, span := Sqrt(sx*sx + sy*sy)
    Loop h {
        y := A_Index-1
        Loop w {
            x := A_Index-1
            if x=0 || y=0 || x=dx || y=dy
                color := 0x808080
            else {
                dist := Abs(Abs(x-dx/2)*sy - Abs(y-dy/2)*sx) / span
                orange := Min(1, Max(0, dist - dpi/96 + 0.5))
                color := (Round(255*orange)<<16) | (Round(136*orange)<<8)
            }
            NumPut("UInt", color, pixels, 4*(w*y+x))
        }
    }
    bmp := DllCall("gdi32\CreateBitmap", "Int",w, "Int",h, "UInt",1, "UInt",32, "Ptr",pixels, "Ptr")
    panel.AddPicture("x0 y0 w" w " h" h, "HBITMAP:" bmp)
    DllCall("SetLayeredWindowAttributes", "Ptr", panel.Hwnd, "UInt",0, "UChar",255, "UInt",2)
    return panel
}

; Keep the PNG at its native device-pixel size. No scaling or font substitution.
CreatePngBadge(name, dpi) {
    if dpi != 96 && dpi != 120 && dpi != 144
        return false
    suffix := dpi = 120 ? "" : (dpi = 96 ? "-100" : "-150")
    path := A_ScriptDir "\" name suffix ".png"
    if !FileExist(path)
        return false
    panel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080020", "VimMode " name)
    try {
        picture := panel.AddPicture("x0 y0", path)
        picture.GetPos(,, &w, &h)
        if w = Round(22*dpi/96) && h = BadgeHeight(w) {
            panel.bw := w, panel.bh := h
            DllCall("SetLayeredWindowAttributes", "Ptr",panel.Hwnd, "UInt",0, "UChar",255, "UInt",2)
            return panel
        }
    }
    panel.Destroy()
    return false
}

ResetBadgeMonitor(*) {
    global badgeMonitor
    badgeMonitor := 0
}

IndicatorDpi(mon) {
    global badgeMonitor, badgeDpi
    if mon && mon = badgeMonitor
        dpi := badgeDpi
    else if DllCall("shcore\GetDpiForMonitor", "Ptr", mon, "Int", 0, "UInt*", &dpi := 0, "UInt*", &dy := 0) || !dpi
        dpi := A_ScreenDPI
    else
        badgeDpi := dpi, badgeMonitor := mon

    return dpi
}

InputBadgeForMonitor(mon, korean, normal := false) {
    dpi := IndicatorDpi(mon)
    key := dpi * 3 + (normal ? 2 : korean)
    if !badgeCache.Has(key) {
        name := normal ? "Normal" : (korean ? "Korean" : "English")
        panel := CreatePngBadge(name, dpi)
        if !panel
            panel := normal ? CreateNormalBadge(dpi) : CreateInputBadge(korean, dpi)
        badgeCache[key] := panel
    }
    return badgeCache[key]
}

CreateInputBadge(korean, dpi) {
    panel := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080020",
        korean ? "VimMode Korean" : "VimMode English")
    panel.BackColor := korean ? "CD2E3A" : "012169"
    w := panel.bw := Round(22 * dpi / 96)
    h := panel.bh := BadgeHeight(w) - (korean ? 2 : 0)
    stripe := korean ? 0 : Round(3 * dpi / 96)
    ; Draw the border and stripes directly so Windows control borders cannot scale over them.
    pixels := Buffer(4*w*h)
    Loop h {
        y := A_Index-1
        Loop w {
            x := A_Index-1
            if x=0 || y=0 || x=w-1 || y=h-1
                color := 0x808080
            else if korean
                color := y < h//2 ? 0xCD2E3A : 0x0047A0
            else
                color := x <= stripe ? 0x40BFFF : 0x012169
            NumPut("UInt", color, pixels, 4*(w*y+x))
        }
    }
    bmp := DllCall("gdi32\CreateBitmap", "Int",w, "Int",h, "UInt",1, "UInt",32, "Ptr",pixels, "Ptr")
    ; Compose text and background once so a later repaint cannot cover the label.
    dc := DllCall("gdi32\CreateCompatibleDC", "Ptr",0, "Ptr")
    oldBmp := DllCall("gdi32\SelectObject", "Ptr",dc, "Ptr",bmp, "Ptr")
    static hangulPixels := Map(96,11, 120,14, 144,18, 168,19, 192,21)
    fontPx := korean ? hangulPixels.Get(dpi, Round(10.5*dpi/96)) : Round(9*dpi/72)
    font := DllCall("gdi32\CreateFontW", "Int", -fontPx, "Int",0, "Int",0, "Int",0,
        "Int",700, "UInt",0, "UInt",0, "UInt",0, "UInt",1, "UInt",0, "UInt",0, "UInt",4, "UInt",0,
        "Str", korean ? "DotumChe" : "Segoe UI", "Ptr")
    oldFont := font ? DllCall("gdi32\SelectObject", "Ptr",dc, "Ptr",font, "Ptr") : 0
    try {
        DllCall("gdi32\SetBkMode", "Ptr",dc, "Int",1)
        DllCall("gdi32\SetTextColor", "Ptr",dc, "UInt",0xFFFFFF)
        rect := Buffer(16)
        top := korean ? (dpi>=120 && dpi<=168 ? 1 : 0) : (dpi=144 ? -1 : 0)
        NumPut("Int",korean ? 0 : stripe+1, "Int",top, "Int",korean ? w : w-1, "Int",h+top, rect)
        DllCall("DrawTextW", "Ptr",dc, "Str",korean ? "한" : "Aa", "Int",-1, "Ptr",rect, "UInt",0x25)
    } finally {
        if oldFont
            DllCall("gdi32\SelectObject", "Ptr",dc, "Ptr",oldFont)
        DllCall("gdi32\SelectObject", "Ptr",dc, "Ptr",oldBmp)
        DllCall("gdi32\DeleteDC", "Ptr",dc)
        if font
            DllCall("gdi32\DeleteObject", "Ptr",font)
    }
    panel.AddPicture("x0 y0 w" w " h" h, "HBITMAP:" bmp)
    DllCall("SetLayeredWindowAttributes", "Ptr", panel.Hwnd, "UInt", 0, "UChar", 255, "UInt", 2)
    return panel
}

; Reuse the same caret sample in all modes. Align the mode tooltip to the right of the badge.
UpdateInputBadge(win, anchor, label) {
    static shown := 0
    if !win || WinExist("A") != win
        return HideIndicators()
    if badgePolicy = "hidden" {
        if shown {
            shown.Hide()
            shown := 0
        }
        return
    }
    mon := DllCall("MonitorFromPoint", "Int64", ((anchor.bottom-1) << 32) | (anchor.x & 0xffffffff), "UInt", 2, "Ptr")
    target := mode = "NORMAL" ? InputBadgeForMonitor(mon, false, true)
        : (label != "" ? InputBadgeForMonitor(mon, label = "한") : 0)
    if shown && shown != target {
        shown.Hide()
        shown := 0
    }
    if !target
        return
    x := anchor.x + 15, y := anchor.bottom
    ; The legacy Korean fallback is two pixels shorter than its slot.
    slotHeight := BadgeHeight(target.bw)

    area := Buffer(40, 0)
    NumPut("UInt", 40, area)
    if DllCall("GetMonitorInfoW", "Ptr", mon, "Ptr", area) {
        x := Max(NumGet(area,20,"Int"), Min(x, NumGet(area,28,"Int")-target.bw))
        if y+slotHeight+4 > NumGet(area,32,"Int")
            y := Max(NumGet(area,24,"Int"), anchor.y-slotHeight-8)
    }
    PlaceBadge(target, x, y + (slotHeight-target.bh)//2)
    shown := target
}

ShowTip(msg) {
    global activeTip
    CoordMode("ToolTip", "Screen")
    CoordMode("Caret", "Screen")
    dpi := DllCall("SetThreadDpiAwarenessContext", "Ptr", -4, "Ptr")
    try {
        for _, badge in badgeCache {
            if DllCall("IsWindowVisible", "Ptr", badge.Hwnd) {
                WinGetPos(&x, &y,,, badge.Hwnd)
                activeTip := ToolTip(msg, x + badge.bw + 3, y)
                PlaceBadge(badge, x, y)
                return
            }
        }
        win := WinExist("A")
        if win && TipCaret(win, &x, &y) && WinExist("A") = win {
            activeTip := ToolTip(msg, x + 15, y + 25)
            return
        }
    } catch {
        ; Fall back to the pointer if focus changed.
    } finally {
        DllCall("SetThreadDpiAwarenessContext", "Ptr", dpi, "Ptr")
    }
    activeTip := ToolTip(msg)
}

BadgeTyping() {
    return typingWindow && A_TickCount - lastTyping < 800 && typingWindow = WinExist("A")
}

PointerNearBadge(x, y, badge) {
    pt := Buffer(8)
    if !DllCall("GetCursorPos", "Ptr", pt)
        return false
    dx := NumGet(pt, 0, "Int") - x, dy := NumGet(pt, 4, "Int") - y
    return dx >= -8 && dx < badge.bw+8 && dy >= -8 && dy < badge.bh+8
}

PlaceBadge(badge, x, y) {
    static lastBadge := 0, lastX := 0, lastY := 0
    rect := Buffer(16)
    if activeTip && DllCall("GetWindowRect", "Ptr", activeTip, "Ptr", rect) {
        w := NumGet(rect,8,"Int") - NumGet(rect,0,"Int")
        h := NumGet(rect,12,"Int") - NumGet(rect,4,"Int")
        mon := DllCall("MonitorFromPoint", "Int64", (y << 32) | (x & 0xffffffff), "UInt", 2, "Ptr")
        area := Buffer(40,0)
        NumPut("UInt",40,area)
        if DllCall("GetMonitorInfoW", "Ptr", mon, "Ptr", area) {
            ; Slide both labels left together, keeping a 3px gap.
            x := Max(NumGet(area,20,"Int"), Min(x, NumGet(area,28,"Int")-badge.bw-3-w))
            top := NumGet(area,24,"Int"), bottom := NumGet(area,32,"Int")
            y := Max(top, Min(y, bottom-Max(badge.bh,h)))
            tx := x+badge.bw+3, ty := Max(top,Min(y+Floor((badge.bh-h)/2),bottom-h))
            if tx != NumGet(rect,0,"Int") || ty != NumGet(rect,4,"Int")
                DllCall("SetWindowPos", "Ptr", activeTip, "Ptr", 0, "Int", tx, "Int", ty,
                    "Int", 0, "Int", 0, "UInt", 0x15)
        }
    }
    hidden := (badgePolicy = "auto" && mode != "NORMAL" && BadgeTyping()) || PointerNearBadge(x, y, badge)
    if badgeSuppressed || hidden {
        if DllCall("IsWindowVisible", "Ptr", badge.Hwnd)
            badge.Hide()
        return
    }
    if badge != lastBadge || x != lastX || y != lastY || !DllCall("IsWindowVisible", "Ptr", badge.Hwnd) {
        DllCall("SetWindowPos", "Ptr", badge.Hwnd, "Ptr", -1, "Int", x, "Int", y,
            "Int", badge.bw, "Int", badge.bh, "UInt", 0x50)
        lastBadge := badge, lastX := x, lastY := y
    }
}

TipCaret(win, &x, &y) {
    try {
        h := ControlGetFocus("ahk_id " win)
        if h && WinGetClass(h) = "Scintilla" && ScintillaCaret(h, &x, &y)
            return true
    }
    if CaretGetPos(&x, &y) && (x || y) && TipInWindow(win, x, y)
        return true
    return AutomationCaret(&x, &y) && TipInWindow(win, x, y)
}

TipInWindow(win, x, y) {
    WinGetPos(&left, &top, &w, &h, "ahk_id " win)
    return x >= left && x < left+w && y >= top && y < top+h
}

ScintillaCaret(h, &x, &y) {
    pos := EditorMsg(h, 2008) ; SCI_GETCURRENTPOS
    pt := Buffer(8)
    NumPut("Int", EditorMsg(h, 2164, 0, pos), "Int", EditorMsg(h, 2165, 0, pos), pt)
    if !DllCall("ClientToScreen", "Ptr", h, "Ptr", pt)
        return false
    x := NumGet(pt, 0, "Int"), y := NumGet(pt, 4, "Int")
    return TipInWindow(h, x, y)
}

; Google Sheets keeps focus on a zero-size combo box during cell selection.
; A live MSAA caret can then refer to the page origin. Check all caret sources.
BrowserCaretVisible(win, x, y, height) {
    if !RegExMatch(WinGetProcessName(win), "i)^(msedge|chrome)\.exe$")
        return true
    focus := FocusedAutomationElement()
    if !focus
        return false
    ComCall(21, focus, "Int*", &kind := 0) ; CurrentControlType
    if kind != 50003 && kind != 50004 ; combo box / edit
        return true
    box := Buffer(16,0)
    ComCall(43, focus, "Ptr", box) ; CurrentBoundingRectangle
    left := NumGet(box,0,"Int"), top := NumGet(box,4,"Int")
    right := NumGet(box,8,"Int"), bottom := NumGet(box,12,"Int")
    if right <= left || bottom <= top
        return false
    return x >= left-2 && x <= right+2 && y < bottom && y+height > top
}

; Rich contenteditable fields can also provide a real MSAA caret above.
BrowserTextEditable(focus) {
    ComCall(16, focus, "Int",10002, "Ptr*",&ptrValue := 0) ; UIA_ValuePatternId
    if !ptrValue
        return false
    valuePattern := ComValue(13,ptrValue,1)
    ComCall(5, valuePattern, "Int*",&readOnly := 1) ; IUIAutomationValuePattern::CurrentIsReadOnly
    return !readOnly
}

; UI Automation TextPattern2 for editors without a system caret.
AutomationCaret(&x, &y, &height := 0, &row := 0, &selected := false) {
    focus := FocusedTextElement(&composer, &monaco)
    if !focus
        return false
    if RegExMatch(WinGetProcessName("A"), "i)^(msedge|chrome)\.exe$") && !BrowserTextEditable(focus)
        return false
    if monaco {
        box := Buffer(16, 0)
        ComCall(43, focus, "Ptr", box) ; CurrentBoundingRectangle, even without a text range
        left := NumGet(box, 0, "Int"), top := NumGet(box, 4, "Int")
        right := NumGet(box, 8, "Int"), bottom := NumGet(box, 12, "Int")
        if right >= left && bottom-top >= 4 && bottom-top <= 80
            row := {left:left, top:top, right:right, bottom:bottom}
    }

    pat := 0
    if !composer && !monaco
        ComCall(16, focus, "Int", 10024, "Ptr*", &pat) ; GetCurrentPattern
    if pat {
        pattern := ComValue(13, pat, 1)
        text2 := ComObjQuery(pattern, "{506A921A-FCC9-409F-B23B-37EB74106872}")
        ComCall(10, text2, "Int*", &active := 0, "Ptr*", &rng := 0) ; GetCaretRange
        if !rng
            return false
        caretRange := ComValue(13, rng, 1)
        if !active
            return false
    } else {
        ; Older TextPattern providers may expose a collapsed selection.
        ComCall(16, focus, "Int", 10014, "Ptr*", &basic := 0)
        if !basic
            return false
        pattern := ComValue(13, basic, 1)
        text1 := ComObjQuery(pattern, "{32EBA289-3583-42C9-9C59-3B6D9A1E9B6A}")
        ComCall(5, text1, "Ptr*", &arr := 0) ; GetSelection
        if !arr
            return false
        ranges := ComValue(13, arr, 1)
        ComCall(3, ranges, "Int*", &count := 0)
        if count != 1
            return false
        ComCall(4, ranges, "Int", 0, "Ptr*", &rng := 0)
        if !rng
            return false
        caretRange := ComValue(13, rng, 1)
        ComCall(5, caretRange, "Int", 0, "Ptr", rng, "Int", 1, "Int*", &distance := 0)
        if monaco {
            selected := distance != 0
            return row && MonacoCaret(row, caretRange, selected, &x, &y, &height)
        }
        if distance != 0
            return false
    }
    if !composer
        return TextRangeCaret(caretRange, &x, &y, &height)

    rect := Buffer(16, 0)
    ComCall(43, focus, "Ptr", rect) ; CurrentBoundingRectangle
    left := NumGet(rect, 0, "Int"), top := NumGet(rect, 4, "Int")
    right := NumGet(rect, 8, "Int"), bottom := NumGet(rect, 12, "Int")
    if right <= left || bottom <= top
        return false
    ComCall(7, text1, "Ptr*", &doc := 0) ; DocumentRange
    if !doc
        return false
    document := ComValue(13, doc, 1)
    ComCall(5, caretRange, "Int", 0, "Ptr", doc, "Int", 0, "Int*", &offset := 0)
    if TextRangeCaret(caretRange, &x, &y, &height) && x >= left && x < right
        && y >= top && y + height <= bottom
        return true
    if offset != 0
        return false
    ; The empty chat editor has a two-line minimum height.
    scale := DllCall("GetDpiForWindow", "Ptr", WinExist("A"), "UInt") / 96
    lineHeight := Min((bottom - top) / 2, 20 * scale)
    height := Round(lineHeight * 0.85)
    x := left, y := top + Floor((lineHeight - height) / 2)
    return height > 1
}

; Monaco can return the entire edit context instead of a caret rectangle.
; Use the actual insertion point or a verified adjacent character boundary.
MonacoCaret(row, r, selected, &x, &y, &height) {
    left := row.left, top := row.top, right := row.right, bottom := row.bottom
    if selected {
        edge := MonacoActiveEdge(r)
        ; The edit context describes only the first row. A collapsed copy of
        ; the selection can be several lines below it, including wrapped rows.
        first := MonacoEndpoint(r,0,left,right)
        last := MonacoEndpoint(r,1,left,right)
        point := ChooseCodeEndpoint(first,last,edge)
        if !point
            return false
        x := point.x, y := point.y, height := point.h
        return true
    }
    direct := MonacoRect(r, left, top, right, bottom, 0)
    if direct && direct.x > left + 1 {
        point := direct
    } else {
        before := MonacoRect(r, left, top, right, bottom, -1)
        after := MonacoRect(r, left, top, right, bottom, 1)
        if before && after && Abs(before.x-after.x) > 2
            return false
        point := before ? before : (after ? after : direct)
    }
    if !point
        return false
    x := point.x, y := point.y, height := point.h
    return true
}

MonacoActiveEdge(r) {
    value := Buffer(24,0)
    try {
        ComCall(9,r,"Int",40037,"Ptr",value) ; UIA_SelectionActiveEndAttributeId
        if NumGet(value,0,"UShort") = 3 {
            active := NumGet(value,8,"Int")
            if active = 1 || active = 2
                return active-1
        }
    } finally {
        DllCall("oleaut32\VariantClear","Ptr",value)
    }
    return -1
}

MonacoEndpoint(r, edge, left, right) {
    ComCall(3,r,"Ptr*",&p := 0)
    if !p
        return false
    copy := ComValue(13,p,1)
    ComCall(15,copy,"Int",1-edge,"Ptr",p,"Int",edge)
    return MonacoRect(copy,left,-2147483648,right,2147483647,0)
}

; When Chromium omits ActiveEnd, the pointer chooses between two measured
; endpoints only. Never use pointer coordinates as the caret itself.
ChooseCodeEndpoint(first, last, edge) {
    global codeDrag
    if edge >= 0
        return edge ? last : first
    drag := codeDrag
    if !drag || drag.win != WinExist("A") {
        ; Keyboard selection: the stationary endpoint is the pre-selection caret.
        global codeAnchor
        anchor := codeAnchor
        if !anchor || anchor.win != WinExist("A")
            return false
        atStart := first && Abs(first.x-anchor.x)<=2 && Abs(first.y+first.h-anchor.bottom)<=3
        atEnd := last && Abs(last.x-anchor.x)<=2 && Abs(last.y+last.h-anchor.bottom)<=3
        return atStart != atEnd ? (atStart ? last : first) : false
    }
    if drag.HasOwnProp("edge")
        return drag.edge ? last : first
    held := GetKeyState("LButton","P")
    if held
        ReadDragPoint(drag)
    if !first || !last
        return false
    if !drag.HasOwnProp("x")
        return last
    if Abs(first.y-last.y) > Max(first.h,last.h)//2
        startCloser := Abs(drag.y-first.y-first.h/2) < Abs(drag.y-last.y-last.h/2)
    else
        startCloser := Abs(drag.x-first.x) < Abs(drag.x-last.x)
    if !held && drag.HasOwnProp("released") && A_TickCount-drag.released > 80
        drag.edge := startCloser ? 0 : 1
    return startCloser ? first : last
}

ReadDragPoint(drag) {
    pt := Buffer(8)
    if DllCall("GetPhysicalCursorPos","Ptr",pt)
        drag.x := NumGet(pt,0,"Int"), drag.y := NumGet(pt,4,"Int")
}

MonacoRect(r, left, top, right, bottom, direction) {
    if direction {
        ComCall(3, r, "Ptr*", &copy := 0)
        if !copy
            return false
        r := ComValue(13, copy, 1)
        ComCall(14, r, "Int", direction > 0, "Int", 0, "Int", direction, "Int*", &moved := 0)
        if moved != direction
            return false
    }
    ComCall(10, r, "Ptr*", &ptr := 0)
    if !ptr
        return false
    b := ComValue(0x2005, ptr, 1)
    if b.MaxIndex() != 3 || b[3] <= 1 || b[2] < 0
        return false
    ; Reject line-sized blocks, off-row fragments and the 1px newline marker.
    if direction {
        if b[2] <= 0 || b[2] > 4*b[3]
            return false
    } else if b[2] > Max(3, b[3]/5)
        return false
    px := Round(b[0] + (direction < 0 ? b[2] : 0))
    if px < left-1 || px > right+1 || b[1] < top-1 || b[1]+b[3] > bottom+1
        return false
    return {x:px, y:Round(b[1]), h:Round(b[3])}
}

TextRangeCaret(caretRange, &x, &y, &height) {
    ComCall(10, caretRange, "Ptr*", &rects := 0) ; GetBoundingRectangles
    if !rects
        return false
    bounds := ComValue(0x2005, rects, 1) ; SAFEARRAY of doubles
    if bounds.MaxIndex() < 3 || bounds[3] <= 0 {
        ; Some editors expose only character rectangles. Move the private UIA
        ; range's start back by one character without changing the selection.
        ComCall(14, caretRange, "Int", 0, "Int", 0, "Int", -1, "Int*", &moved := 0)
        if moved != -1
            return false
        ComCall(10, caretRange, "Ptr*", &previous := 0)
        if !previous
            return false
        bounds := ComValue(0x2005, previous, 1)
        if bounds.MaxIndex() != 3 || bounds[3] <= 0 || bounds[2] <= 0
            return false
        x := Round(bounds[0]+bounds[2])
    } else
        x := Round(bounds[0])
    height := Round(bounds[3])
    y := Round(bounds[1])
    return true
}

HideTip() {
    global activeTip
    activeTip := 0
    ToolTip()
}
