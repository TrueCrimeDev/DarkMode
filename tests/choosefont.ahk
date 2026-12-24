#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular_Alpha.ahk
#Include shared\Harness.ahk

; DarkDialogs.ChooseFont.

subclassesBefore := Subclass.Count
app := DarkGui(, "Font dialog test"), app.Show("w200 h100")
name := FileExist(A_WinDir "\Fonts\arial.ttf") ? "Arial" : "Liberation Sans"

seen := PressInDialog(1), font := DarkDialogs.ChooseFont("s14 bold italic underline cFF8800", name, app)
Check("OK returns the font name", font.Name, name)
Check("OK returns the options", font.Options, "norm s14 w700 cFF8800 italic underline")
Check("the font dialog is dark", seen.bg, DarkTheme.Colors["Background"])
app.SetFont(font.Options, font.Name)
Check("the result goes straight into SetFont", app.Add("Text", , "x").Hwnd > 0)
PressInDialog(2)
Check("Cancel returns an empty string", DarkDialogs.ChooseFont(, , app), "")
app.Destroy()
Check("closed dialogs leave nothing behind", WaitFor(() => Subclass.Count = subclassesBefore))
Check("group box captions are freed", _DarkGroupBox.GroupTexts.Count, 0)
Finish()
