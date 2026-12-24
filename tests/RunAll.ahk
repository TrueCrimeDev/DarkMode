#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular.ahk

; Runs every test file with the interpreter that runs this script.
;   Double-click it for a results window. Select a row to read its checks.
;   RunAll.ahk /console prints the results instead; exit code 1 means a failure.
; Test windows and dialogs open and close by themselves while it runs.

TESTS := [
    ["main\Core.ahk",         "Main",   "Every standard control"],
    ["alpha\Core.ahk",        "Alpha",  "Every standard control"],
    ["win32\Core.ahk",        "Win32",  "Every standard control"],
    ["main\Extras.ahk",       "Main",   "Menu bar, tooltips, scaling"],
    ["alpha\Extras.ahk",      "Alpha",  "Menu bar, tooltips, scaling"],
    ["win32\Extras.ahk",      "Win32",  "Menu bar, tooltips, scaling"],
    ["main\MsgBox.ahk",       "Main",   "MsgBox and InputBox"],
    ["alpha\MsgBox.ahk",      "Alpha",  "MsgBox and InputBox"],
    ["win32\MsgBox.ahk",      "Win32",  "MsgBox and InputBox"],
    ["main\Toolbar.ahk",      "Main",   "Toolbar and IP address"],
    ["alpha\Toolbar.ahk",     "Alpha",  "Toolbar and IP address"],
    ["main\ReBar.ahk",        "Main",   "ReBar and Rich Edit"],
    ["alpha\ReBar.ahk",       "Alpha",  "ReBar and Rich Edit"],
    ["main\RawControls.ahk",  "Main",   "Controls made by hand"],
    ["alpha\RawControls.ahk", "Alpha",  "Controls made by hand"],
    ["main\ChooseColor.ahk",  "Main",   "Colour dialog"],
    ["alpha\ChooseColor.ahk", "Alpha",  "Colour dialog"],
    ["main\ChooseFont.ahk",   "Main",   "Font dialog"],
    ["alpha\ChooseFont.ahk",  "Alpha",  "Font dialog"],
    ["main\Import.ahk",       "Main",   "Loaded with #Import"],
    ["main\Version20.ahk",    "Main",   "Script written for v2.0"]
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
    passed " checks passed, " failed " failed" (files ? " in " files " test files" : "")
    . (skipped ? ", " skipped " test files skipped" : "") " on AutoHotkey " A_AhkVersion

if A_Args.Length && A_Args[1] = "/console" {
    Print(line) => FileAppend(line "`n", "*", "UTF-8-RAW")
    passed := failed := files := skipped := 0
    for t in TESTS {
        r := RunTest(t[1])
        Print(Format("{:-24} {:-27} {:-6} {:3} ok {:3} failed {:6}s", r.result, t[3], t[2], r.passed, r.failed, r.seconds))
        if r.result = "FAILED"
            files++, Print(r.text)
        skipped += SubStr(r.result, 1, 7) = "Skipped", passed += r.passed, failed += r.failed
    }
    Print(Summary(passed, failed, files, skipped))
    ExitApp(files ? 1 : 0)
}

app := DarkGui(, "DarkMode tests")
app.SetFont("s16", "Segoe UI")
title := app.Add("Text", "x16 y12 w560 h32")
app.SetFont("s10")
note := app.Add("Text", "x16 y46 w560 cFontDim")
again := app.Add("Button", "+Accent x584 y20 w120 h30", "Run again")
list := app.Add("ListView", "x16 y78 w688 h400 -Multi", ["Test", "Build", "Passed", "Failed", "Time", "Result"])
for width in [210, 70, 70, 70, 70]
    list.ModifyCol(A_Index, width (A_Index > 2 ? " Integer Right" : ""))
list.ModifyCol(6, 175)  ; leaves room for a vertical scrollbar
caption := app.Add("Text", "x16 y490 w688 cFontDim")
details := app.Add("Edit", "x16 y512 w674 h150 +ReadOnly +Multi +VScroll")
rail := DarkScrollbar(app, details)
results := Map()
list.OnEvent("ItemSelect", (ctrl, row, selected) => selected && ShowDetails(row))
again.OnEvent("Click", RunEverything)
app.OnEvent("Close", (*) => ExitApp())
app.Show("w720 h678")
RunEverything()

ShowDetails(row) {
    if !results.Has(row)
        return
    caption.Text := TESTS[row][3] ", " TESTS[row][2] " build (tests\" TESTS[row][1] ")"
    details.Value := StrReplace(results[row].text, "`n", "`r`n")
}

Headline(text, failed := false) {
    title.SetTextColor(failed ? "Error" : "Success")
    title.Text := text
}

RunEverything(*) {
    again.Enabled := false
    results.Clear(), list.Delete(), details.Value := caption.Text := ""
    for t in TESTS
        list.Add(, t[3], t[2])
    passed := failed := files := skipped := 0
    first := 1  ; the row to show at the end: the first failure, if any
    note.Text := "AutoHotkey " A_AhkVersion ". Test windows open and close by themselves."
    for t in TESTS {
        row := A_Index
        list.Modify(row, "Vis Col6", "Running...")
        Headline("Running " row " of " TESTS.Length, files > 0)
        r := results[row] := RunTest(t[1])
        list.Modify(row, , , , r.passed, r.failed, r.seconds " s", r.result)
        files += r.result = "FAILED", skipped += SubStr(r.result, 1, 7) = "Skipped"
        passed += r.passed, failed += r.failed
        if r.result = "FAILED" && files = 1
            first := row
    }
    list.Modify(first, "Select Focus Vis"), ShowDetails(first)
    Headline(files ? files " of " TESTS.Length " test files failed" : "All tests passed", files > 0)
    note.Text := Summary(passed, failed, files, skipped)
    again.Enabled := true
}
