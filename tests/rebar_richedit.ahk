#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular_Alpha.ahk
#Include shared\Harness.ahk

; AddReBar and AddRichEdit.

subclassesBefore := Subclass.Count
app := DarkGui(, "ReBar and Rich Edit test")
clicks := [], changes := []
tb := app.AddToolbar("x0 y0 w200")
go := tb.AddItem("Go", (*) => clicks.Push(1))
ed := app.Add("Edit", "x0 y0 w100 h24", "abc")
ed.OnEvent("Change", (*) => changes.Push(1))
bar := app.AddReBar("x0 y0 w400")
bar.AddBand(tb)
bar.AddBand(ed, "Find", 160)
bar.AddBand(app.Add("CheckBox", "w100 h20", "Row 2"), , , "Break NoGrip")
re := app.AddRichEdit("x10 y90 w300 h100", "plain red plain")
app.Show("w420 h220")

; ---- rebar ----
Check("rebar has three bands", SendMessage(0x40C, 0, 0, bar), 3)  ; RB_GETBANDCOUNT
Check("rebar wraps to two rows", SendMessage(0x40D, 0, 0, bar), 2)  ; RB_GETROWCOUNT
Check("a band adopts its control", DllCall("GetParent", "Ptr", ed.Hwnd, "Ptr"), bar.Hwnd)
rc := DM_RECT()
DllCall("GetClientRect", "Ptr", bar.Hwnd, "Ptr", rc)
Check("rebar is dark", Px(bar.Hwnd, rc.right - 3, rc.bottom - 4), DarkTheme.Colors["Header"])
Check("Edit in a band is dark", Px(ed.Hwnd, 90, 20), DarkTheme.Colors["Controls"])
DllCall("GetClientRect", "Ptr", tb.Hwnd, "Ptr", rc)
Check("toolbar in a band is dark", Px(tb.Hwnd, rc.right - 2, 1), DarkTheme.Colors["Header"])
SendMessage(0x433, go, rc.Ptr, tb)  ; TB_GETRECT
at := ((rc.top + rc.bottom) // 2 << 16) | ((rc.left + rc.right) // 2)
PostMessage(0x201, 1, at, tb), PostMessage(0x202, 0, at, tb)
Check("toolbar click works inside a band", WaitFor(() => clicks.Length = 1))
ed.Focus(), SendMessage(0x102, Ord("z"), 0, ed)  ; WM_CHAR
Check("Edit Change event works inside a band", WaitFor(() => changes.Length = 1))

; ---- Rich Edit ----
Select(first, last) {
    range := DM_CHARRANGE(), range.cpMin := first, range.cpMax := last
    SendMessage(0x437, 0, range.Ptr, re)  ; EM_EXSETSEL
}
ColorOf(first, last) {
    Select(first, last)
    cf := DM_CHARFORMATW(), cf.cbSize := cf.Size
    SendMessage(0x43A, 1, cf.Ptr, re)  ; EM_GETCHARFORMAT
    return cf.dwMask & 0x40000000 ? DarkTheme.BGRtoRGB(cf.crTextColor) : "mixed"
}
Check("Rich Edit is dark", Px(re.Hwnd, 290, 90), DarkTheme.Colors["Controls"])
Check("Rich Edit text uses the palette", ColorOf(0, 15), DarkTheme.Colors["Font"])
Select(6, 9), _DarkRichEdit._SetColor(re.Hwnd, 1, 0xFF0000)
Check("one word can have its own colour", ColorOf(0, 15), "mixed")
Select(2, 4), SendMessage(0xB9, 0, 0, re)  ; EM_SETMODIFY off
DarkTheme.ApplyPreset("Light")
sel := DM_CHARRANGE(), SendMessage(0x434, 0, sel.Ptr, re)  ; EM_EXGETSEL
Check("a palette change keeps the selection", sel.cpMin "-" sel.cpMax, "2-4")
Check("a palette change keeps the modified flag", SendMessage(0xB8, 0, 0, re), 0)
Check("plain text follows the Light preset", ColorOf(0, 6), DarkTheme.Colors["Font"])
Check("the coloured word keeps its colour", ColorOf(6, 9), 0xFF0000)
Check("Rich Edit follows the Light preset", Px(re.Hwnd, 290, 90), DarkTheme.Colors["Controls"])
re.Enabled := false
Check("disabled Rich Edit uses the disabled colour", Px(re.Hwnd, 290, 90), DarkTheme.Colors["DisabledBg"])
long := ""
loop 4000
    long .= "line " A_Index "`r`n"
re.Text := long
started := A_TickCount
DarkTheme.ApplyPreset("Default")
Check("4,000 lines change colour within 2 seconds", A_TickCount - started < 2000)

app.Destroy()
Check("closing the window removes every subclass", WaitFor(() => Subclass.Count = subclassesBefore))
Check("Rich Edit colours are freed", _DarkRichEdit._fontColor.Count, 0)
Finish()
