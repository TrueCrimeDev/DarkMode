#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular.ahk

; Runs every test file with the interpreter that runs this script.
;   Double-click it for a results window. Select a row to read its checks.
;   RunAll.ahk /console prints the results instead; exit code 1 means a failure.
; Test windows and dialogs open and close by themselves while it runs.

TESTS := [
    ["core_main.ahk",         "Main",  "Every standard control"],
    ["core_alpha.ahk",        "Alpha", "Every standard control"],
    ["core_win32.ahk",        "Win32", "Every standard control"],
    ["msgbox_main.ahk",       "Main",  "MsgBox and InputBox"],
    ["msgbox_alpha.ahk",      "Alpha", "MsgBox and InputBox"],
    ["msgbox_win32.ahk",      "Win32", "MsgBox and InputBox"],
    ["toolbar_ipaddress.ahk", "Alpha", "Toolbar and IP address"],
    ["rebar_richedit.ahk",    "Alpha", "ReBar and Rich Edit"],
    ["attach_raw.ahk",        "Alpha", "Controls made by hand"],
    ["choosecolor.ahk",       "Alpha", "Colour dialog"],
    ["choosefont.ahk",        "Alpha", "Font dialog"]
]

/** Runs one file in its own process and reads the results it printed. */
RunTest(file) {
    log := A_Temp "\darkmode_test_" ProcessExist() ".txt"
    started := A_TickCount
    code := RunWait(A_ComSpec ' /c ""' A_AhkPath '" /ErrorStdOut=UTF-8 "' A_ScriptDir "\" file '" > "' log '" 2>&1"', A_ScriptDir, "Hide")
    text := Trim(FileRead(log, "UTF-8"), "`r`n")
    FileDelete(log)
    r := { passed: 0, failed: 0, seconds: Round((A_TickCount - started) / 1000, 1), text: text }
    loop parse text, "`n", "`r"
        r.passed += SubStr(A_LoopField, 1, 5) = "ok   ", r.failed += SubStr(A_LoopField, 1, 5) = "FAIL "
    if InStr(text, "Module not found") && InStr(text, "Win32\")
        r.result := "Skipped: needs win32.ahk"
    else if RegExMatch(text, "requires AutoHotkey (v2\.1-alpha\.\d+)", &m)
        r.result := "Skipped: needs " m[1]
    else if SubStr(text, 1, 5) = "SKIP "
        r.result := "Skipped: high contrast"
    else
        r.result := code = 0 && r.failed = 0 && r.passed ? "Passed" : "FAILED"
    return r
}

Summary(passed, failed, files, skipped) =>
    passed " checks passed, " failed " failed" (files ? " (" files " test files FAILED)" : "")
    . (skipped ? ", " skipped " test files skipped" : "") " on AutoHotkey " A_AhkVersion

if A_Args.Length && A_Args[1] = "/console" {
    Print(line) => FileAppend(line "`n", "*", "UTF-8-RAW")
    passed := failed := files := skipped := 0
    for t in TESTS {
        r := RunTest(t[1])
        Print(Format("{:-24} {:-22} {:-6} {:3} ok {:3} failed {:6}s", r.result, t[3], t[2], r.passed, r.failed, r.seconds))
        if r.result = "FAILED"
            files++, Print(r.text)
        skipped += SubStr(r.result, 1, 7) = "Skipped", passed += r.passed, failed += r.failed
    }
    Print(Summary(passed, failed, files, skipped))
    ExitApp(files ? 1 : 0)
}

app := DarkGui(, "DarkMode tests")
app.SetFont("s10", "Segoe UI")
list := app.Add("ListView", "x12 y12 w700 h290 -Multi", ["Test", "Build", "Passed", "Failed", "Time", "Result"])
for width in [210, 70, 70, 70, 70]
    list.ModifyCol(A_Index, width (A_Index > 2 ? " Integer Right" : ""))
list.ModifyCol(6, "AutoHdr")  ; the rest of the width
details := app.Add("Edit", "x12 y312 w700 h220 +ReadOnly +Multi +VScroll")
again := app.Add("Button", "+Accent x592 y542 w120 h30", "Run again")
status := app.Add("StatusBar")
results := Map()
list.OnEvent("ItemSelect", (ctrl, row, selected) => selected && ShowDetails(row))
again.OnEvent("Click", RunEverything)
app.OnEvent("Close", (*) => ExitApp())
app.Show("w724 h610")
RunEverything()

ShowDetails(row) {
    if results.Has(row)
        details.Value := StrReplace(results[row].text, "`n", "`r`n")
}

RunEverything(*) {
    again.Enabled := false
    results.Clear(), list.Delete(), details.Value := ""
    for t in TESTS
        list.Add(, t[3], t[2])
    passed := failed := files := skipped := 0
    first := 1  ; the row to show at the end: the first failure, if any
    for t in TESTS {
        row := A_Index
        list.Modify(row, "Vis Col6", "Running...")
        status.SetText("  Running " row " of " TESTS.Length)
        r := results[row] := RunTest(t[1])
        list.Modify(row, , , , r.passed, r.failed, r.seconds " s", r.result)
        files += r.result = "FAILED", skipped += SubStr(r.result, 1, 7) = "Skipped"
        passed += r.passed, failed += r.failed
        if r.result = "FAILED" && files = 1
            first := row
    }
    list.Modify(first, "Select Focus Vis"), ShowDetails(first)
    status.SetText("  " Summary(passed, failed, files, skipped))
    again.Enabled := true
}
