#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular_Alpha.ahk
#Include shared\Harness.ahk

; DarkDialogs.ChooseColor.

subclassesBefore := Subclass.Count
app := DarkGui(, "Colour dialog test"), app.Show("w200 h100")

seen := PressInDialog(1), color := DarkDialogs.ChooseColor(0x123456, app)
Check("OK returns the colour as RGB", Format("{:06X}", color), "123456")
Check("the colour dialog is dark", seen.bg, DarkTheme.Colors["Background"])
PressInDialog(1)
Check("black comes back as 0, not as empty", DarkDialogs.ChooseColor(0, app) == 0)
PressInDialog(2)
Check("Cancel returns an empty string", DarkDialogs.ChooseColor(0, app), "")
app.Destroy()
Check("closed dialogs leave nothing behind", WaitFor(() => Subclass.Count = subclassesBefore))
Check("group box captions are freed", _DarkGroupBox.GroupTexts.Count, 0)
Finish()
