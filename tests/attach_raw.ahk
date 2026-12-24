#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular_Alpha.ahk
#Include shared\Harness.ahk

; The new controls when the script made them itself: Attach, Detach, Tab3
; pages, and high contrast.

_DarkCommonControls.Ensure()
DllCall("LoadLibrary", "Str", "Msftedit.dll", "Ptr")
subclassesBefore := Subclass.Count
clicks := []
ClickFirstItem(tb) => (PostMessage(0x201, 1, 0x80008, tb), PostMessage(0x202, 0, 0x80008, tb))

; ---- raw controls on a plain Gui ----
app := Gui(, "Raw controls test")
tb := app.Add("Custom", "ClassToolbarWindow32 x0 y0 w300 h30 +0x84C")
SendMessage(0x41E, DM_TBBUTTON().Size, 0, tb)  ; TB_BUTTONSTRUCTSIZE
btn := DM_TBBUTTON(), btn.iBitmap := -2, btn.idCommand := 77, btn.fsState := 4, btn.fsStyle := 0x10
label := "Raw", btn.iString := StrPtr(label)
SendMessage(0x444, 1, btn.Ptr, tb)  ; TB_ADDBUTTONSW
ip := app.Add("Custom", "ClassSysIPAddress32 x10 y50 w180 h26")
re := app.Add("Custom", "ClassRICHEDIT50W x10 y90 w200 h50 +4", "raw text")
app.Show("w320 h160")
DarkGui.Attach(app)
Check("Attach styles a raw toolbar", Px(tb.Hwnd, 290, 25), DarkTheme.Colors["Header"])
Check("Attach styles a raw IP address", Px(ip.Hwnd, 3, 3), DarkTheme.Colors["Controls"])
Check("Attach styles a raw Rich Edit", Px(re.Hwnd, 190, 40), DarkTheme.Colors["Controls"])
later := app.AddToolbar("x0 y140 w100"), later.AddItem("X")
Check("AddToolbar works on an attached Gui", Px(later.Hwnd, 95, 3), DarkTheme.Colors["Header"])
DarkGui.Detach(app)
Check("Detach hands the toolbar back", Px(tb.Hwnd, 290, 25) != DarkTheme.Colors["Header"])
Check("Detach removes AddToolbar", !HasMethod(app, "AddToolbar"))
DarkGui.Attach(app)
Check("Attach works a second time", Px(later.Hwnd, 95, 3), DarkTheme.Colors["Header"])
app.Destroy()
Check("closing the window removes every subclass", WaitFor(() => Subclass.Count = subclassesBefore))

; ---- on a Tab3 page ----
app := DarkGui(, "Tab3 test")
tab := app.Add("Tab3", "x0 y0 w400 h200", ["One"])
tb := app.AddToolbar("x20 y40 w200"), tb.AddItem("In tab", (*) => clicks.Push("tab"))
tab.UseTab(), app.Show("w420 h220")
Check("toolbar on a Tab3 page is dark", Px(tb.Hwnd, 195, 3), DarkTheme.Colors["Header"])
ClickFirstItem(tb)
Check("toolbar click works on a Tab3 page", WaitFor(() => clicks.Length = 1))
app.Destroy()
Check("closing the Tab3 window removes every subclass", WaitFor(() => Subclass.Count = subclassesBefore))

; ---- high contrast: stock looks, working controls ----
DarkTheme.DefineProp("IsHighContrast", { Call: (*) => true })
app := DarkGui(, "High contrast test")
tb := app.AddToolbar("x0 y0 w200"), tb.AddItem("HC", (*) => clicks.Push("contrast"), "shell32.dll,1")
ip := app.AddIPAddress("x0 y50 w150 h24", "1.2.3.4")
app.AddRichEdit("x0 y80 w150 h40", "x")
app.Show("w220 h130")
Check("high contrast leaves the toolbar stock", Px(tb.Hwnd, 195, 3) != DarkTheme.Colors["Header"])
ClickFirstItem(tb)
Check("toolbar click works in high contrast", WaitFor(() => clicks.Length = 2))
Check("IP address works in high contrast", ip.Address, "1.2.3.4")
app.Destroy()
Check("the high contrast window leaves nothing behind"
    , WaitFor(() => Subclass.Count + _DarkToolbar._imageLists.Count = subclassesBefore))
Finish()
