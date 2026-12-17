#Requires AutoHotkey v2.0

EN := DllCall(
    "LoadKeyboardLayout",
    "Str", "00000409",
    "UInt", 1,
    "Ptr"
)

UK := DllCall(
    "LoadKeyboardLayout",
    "Str", "00000422",
    "UInt", 1,
    "Ptr"
)

RU := DllCall(
    "LoadKeyboardLayout",
    "Str", "00000419",
    "UInt", 1,
    "Ptr"
)

setLayout(hkl) {
    ; GUITHREADINFO:
    ; 2 DWORD + 6 HWND + RECT
    size := 8 + 6 * A_PtrSize + 16

    guiInfo := Buffer(size, 0)
    NumPut("UInt", size, guiInfo, 0)

    ; 0 means: get information about the foreground thread
    if !DllCall(
        "GetGUIThreadInfo",
        "UInt", 0,
        "Ptr", guiInfo.Ptr
    ) {
        return
    }

    ; hwndFocus follows hwndActive in GUITHREADINFO
    hwndFocus := NumGet(guiInfo, 8 + A_PtrSize, "Ptr")

    ; Fallback to hwndActive if no focused child window was returned
    hwndActive := NumGet(guiInfo, 8, "Ptr")
    hwndTarget := hwndFocus ? hwndFocus : hwndActive

    if hwndTarget {
        DllCall(
            "PostMessage",
            "Ptr", hwndTarget,
            "UInt", 0x50,
            "Ptr", 0,
            "Ptr", hkl
        )
    }
}
CapsLock::setLayout(EN)
+CapsLock::setLayout(UK)
^CapsLock::setLayout(RU)

SetCapsLockState("AlwaysOff")

CapsLock & F1::
{
    hkl := DllCall("GetKeyboardLayout", "UInt", 0, "Ptr")
    MsgBox Format("HKL: 0x{:X}", hkl)
}

; Двойной левый Ctrl → Home
; Слушаем ОТПУСКАНИЕ (~LCtrl Up), а не нажатие.
; Так исключаем повторные keydown-события при удержании клавиши.
; Двойной тап = отпустил → снова отпустил в пределах 300 мс.
~LCtrl Up::
{
    if (A_PriorHotkey = "~LCtrl Up" && A_TimeSincePriorHotkey < 300)
        Send "{Home}"
}

; Двойной правый Ctrl → End
; Аналогично: реагируем только на keyup.
~RCtrl Up::
{
    if (A_PriorHotkey = "~RCtrl Up" && A_TimeSincePriorHotkey < 300)
        Send "{End}"
}

; Оба Ctrl одновременно → начало строки + "> "
LCtrl & RCtrl::
{
    Send "{Home}"
    Send "> "
}

#!t::
{
    key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    mode := !RegRead(key, "AppsUseLightTheme", 1)

    RegWrite(mode, "REG_DWORD", key, "AppsUseLightTheme")
    RegWrite(mode, "REG_DWORD", key, "SystemUsesLightTheme")

    DllCall("SendMessageTimeoutW",
        "Ptr", 0xFFFF,
        "UInt", 0x001A,
        "Ptr", 0,
        "Str", "ImmersiveColorSet",
        "UInt", 0x0002,
        "UInt", 1000,
        "Ptr*", 0)
}
