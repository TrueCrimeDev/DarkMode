; Test helpers. A test file includes one build of the library, then this file.
; Results go to stdout as "ok   name" / "FAIL name  got=... want=...", which
; RunAll.ahk reads. Started on its own (a double-click, no stdout), a test
; shows its results in a message box instead.
; Exit codes: 0 passed or skipped, 2 failed checks, 3 unhandled error, 4 timed out.

#NoTrayIcon

class Test {
    static passed := 0, failed := 0
    static lines := []
    static hasStdout := true

    static Log(line) {
        this.lines.Push(line)
        if !this.hasStdout
            return
        try FileAppend(line "`n", "*", "UTF-8-RAW")
        catch
            this.hasStdout := false
    }

    static Exit(code) {
        if !this.hasStdout {
            DarkDialogs.Uninstall()
            text := ""
            for line in this.lines
                text .= line "`n"
            MsgBox(text, A_ScriptName ": " (code ? "FAILED" : "passed"))
        }
        ExitApp(code)
    }
}

Check(name, got, want := true) {
    if got = want
        Test.passed++, Test.Log("ok   " name)
    else
        Test.failed++, Test.Log("FAIL " name "  got=" got " want=" want)
}

Finish() {
    Test.Log(Test.passed " passed, " Test.failed " failed")
    Test.Exit(Test.failed ? 2 : 0)
}

/** Polls until fn() is true, so no check depends on a fixed delay. */
WaitFor(fn, timeout := 3000) {
    end := A_TickCount + timeout
    while !fn() {
        if A_TickCount > end
            return false
        Sleep(20)
    }
    return true
}

/** Client pixel as 0xRRGGBB, after pending paints. */
Px(hwnd, x, y) {
    static RDW := 0x185  ; INVALIDATE | ERASE | ALLCHILDREN | UPDATENOW
    DllCall("RedrawWindow", "Ptr", hwnd, "Ptr", 0, "Ptr", 0, "UInt", RDW)
    dc := DllCall("GetDC", "Ptr", hwnd, "Ptr")
    color := DllCall("gdi32\GetPixel", "Ptr", dc, "Int", x, "Int", y, "UInt")
    DllCall("ReleaseDC", "Ptr", hwnd, "Ptr", dc)
    return ((color & 0xFF) << 16) | (color & 0xFF00) | ((color >> 16) & 0xFF)
}

/** Average brightness of a window's client area, 0 (black) to 255 (white). */
Brightness(hwnd) {
    static RDW := 0x185
    rc := Buffer(16, 0)
    DllCall("GetClientRect", "Ptr", hwnd, "Ptr", rc)
    w := NumGet(rc, 8, "Int"), h := NumGet(rc, 12, "Int")
    DllCall("RedrawWindow", "Ptr", hwnd, "Ptr", 0, "Ptr", 0, "UInt", RDW)
    dc := DllCall("GetDC", "Ptr", hwnd, "Ptr")
    total := count := 0
    loop 24 {
        x := (2 * A_Index - 1) * w // 48
        loop 10 {
            c := DllCall("gdi32\GetPixel", "Ptr", dc, "Int", x, "Int", (2 * A_Index - 1) * h // 20, "UInt")
            if c != 0xFFFFFFFF
                total += 0.299 * (c & 0xFF) + 0.587 * ((c >> 8) & 0xFF) + 0.114 * ((c >> 16) & 0xFF), count++
        }
    }
    DllCall("ReleaseDC", "Ptr", hwnd, "Ptr", dc)
    return count ? Round(total / count) : -1
}

/**
 * Waits for this script's next dialog, records it, then presses a button.
 * Call it just before the code that opens the dialog.
 * @param {Integer} button - control ID to press (1 OK, 2 Cancel, 6 Yes)
 * @param {String} [title] - only a dialog with this title
 * @param {Func} [before] - runs while the dialog is up, before the press
 * @returns {Object} bg (pixel near the corner), text, subclasses
 */
PressInDialog(button, title := "", before := 0) {
    seen := { bg: "no dialog", text: "", subclasses: 0 }
    look() {
        hwnd := WinExist(title " ahk_class #32770 ahk_pid " ProcessExist())
        if !hwnd
            return
        SetTimer(look, 0)
        seen.bg := Px(hwnd, 2, 2), seen.text := WinGetText(hwnd), seen.subclasses := Subclass.Count
        if before
            before()
        PostMessage(0x111, button, 0, , hwnd)  ; WM_COMMAND
    }
    SetTimer(look, 50)
    return seen
}

_TestError(e, *) {
    Test.Log("FAIL unhandled " Type(e) ": " e.Message (e.Extra = "" ? "" : " (" e.Extra ")") " at " e.File ":" e.Line)
    Test.Exit(3)
    return 1
}
OnError(_TestError)

_TestTimeout() {
    Test.Log("FAIL timed out after 2 minutes")
    Test.Exit(4)
}
SetTimer(_TestTimeout, -120000)

; The library leaves windows stock under high contrast, so there is no dark to test.
if DarkTheme.IsHighContrast() {
    Test.Log("SKIP Windows high contrast is on")
    Test.Exit(0)
}
