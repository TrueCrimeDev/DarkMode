; MsgBox and InputBox after DarkDialogs.Install(). Runs against whichever build
; the including file chose. Before the fix every call here threw an error.

subclassesBefore := Subclass.Count
dark := DarkTheme.Colors["Background"]
DarkDialogs.Install()

seen := PressInDialog(1), MsgBox("Only text")
Check("MsgBox with text only shows that text", InStr(seen.text, "Only text") > 0)
seen := PressInDialog(6), result := MsgBox("Body", "Title", "YesNoCancel")
Check("MsgBox returns the pressed button", result, "Yes")
Check("MsgBox shows its text", InStr(seen.text, "Body") > 0)
Check("MsgBox is dark", seen.bg, dark)

inner := 0
OpenInner() {
    global inner := PressInDialog(1, "Inner")
    MsgBox("In", "Inner")
}
outer := PressInDialog(1, "Outer", OpenInner), MsgBox("Out", "Outer")
Check("a MsgBox opened over another is dark", inner.bg, dark)
Check("the first MsgBox is dark too", outer.bg, dark)

seen := PressInDialog(1), box := InputBox("Prompt", "Title", , "typed")
Check("InputBox returns its result", box.Result, "OK")
Check("InputBox returns its value", box.Value, "typed")
Check("InputBox is dark", seen.bg, dark)
seen := PressInDialog(2)
Check("InputBox reports Cancel", InputBox("Prompt").Result, "Cancel")

DarkDialogs.Uninstall()
seen := PressInDialog(1), MsgBox("Plain")
Check("MsgBox is stock again after Uninstall", IsNumber(seen.bg) && seen.bg != dark)

DarkGui.Global()
seen := PressInDialog(1), MsgBox("Global")
Check("DarkGui.Global() makes MsgBox dark", seen.bg, dark)
DarkGui.Global(false)
Check("closed dialogs leave nothing behind", WaitFor(() => Subclass.Count = subclassesBefore))
Finish()
