 ; One writer per field. Only the latest state matters, even if rendering stalls.
; 0 state, 4 worker HWND, 8 typing tick, 12 typing HWND, 16 tip sequence, 20 tip.
modes := ["INSERT","NORMAL","VISUAL","VISUAL LINE","VISUAL BLOCK","BLOCK INSERT","ONE","REPLACE","SEARCH"]
MapDisplay(pid, create) {
    name := "Local\VimDisplay-" pid
    mappingHandle := create ? DllCall("CreateFileMappingW","Ptr",-1,"Ptr",0,"UInt",4,"UInt",0,"UInt",1024,"Str",name,"Ptr")
                   : DllCall("OpenFileMappingW","UInt",6,"Int",0,"Str",name,"Ptr")
    if !mappingHandle
        throw OSError()
    ptr := DllCall("MapViewOfFile","Ptr",mappingHandle,"UInt",6,"UInt",0,"UInt",0,"UPtr",1024,"Ptr")
    ; Keep the named handle alive for worker restarts. OS closes it on exit.
    if !ptr
        throw OSError()
    return ptr ; released by Windows on process exit
}
