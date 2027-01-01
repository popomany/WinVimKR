EditorMsg(hwnd, msg, w := 0, l := 0) {
    return SendMessage(msg, w, l,, "ahk_id " hwnd,,,, 200)
}

IsCodeWindow(win) {
    return RegExMatch(WinGetProcessName(win), "i)^Code(?: - Insiders)?\.exe$")
        && WinGetClass(win) = "Chrome_WidgetWin_1"
}
; Query the current element for each command: editor and webview can share an HWND.
FocusedAutomationElement() {
    static uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
    ComCall(8, uia, "Ptr*", &el := 0)
    return el ? ComValue(13, el, 1) : false
}

FocusedTextElement(&composer, &monaco) {
    focus := FocusedAutomationElement()
    if !focus
        return false
    ComCall(30, focus, "Ptr*", &namePtr := 0) ; CurrentClassName
    try {
        className := namePtr ? StrGet(namePtr, "UTF-16") : ""
        composer := RegExMatch(className, "(^|\s)ProseMirror(\s|$)")
        monaco := InStr(className, "native-edit-context") && IsCodeWindow(WinExist("A"))
    } finally {
        if namePtr
            DllCall("oleaut32\SysFreeString", "Ptr", namePtr)
    }
    return focus
}
