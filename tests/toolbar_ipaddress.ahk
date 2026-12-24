#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Off
#Include ..\DarkModeModular_Alpha.ahk
#Include shared\Harness.ahk

; AddToolbar and AddIPAddress.

subclassesBefore := Subclass.Count
app := DarkGui(, "Toolbar and IP address test")
clicks := []
Clicked(ctrl, id) => clicks.Push(id)
tb := app.AddToolbar("x0 y0 w400")
new  := tb.AddItem("New", Clicked, "shell32.dll,1")
tb.AddSep()
wrap := tb.AddItem("Wrap", Clicked, , "Check Checked")
off  := tb.AddItem("Off", Clicked, , "Disabled")
tip  := tb.AddItem("Tip", Clicked, "shell32.dll,2", "IconOnly")
ip := app.AddIPAddress("x10 y60 w180 h26", "10.20.30.40")
app.Show("w420 h200")

ClickItem(id) {
    rc := DM_RECT()
    SendMessage(0x433, id, rc.Ptr, tb)  ; TB_GETRECT
    at := ((rc.top + rc.bottom) // 2 << 16) | ((rc.left + rc.right) // 2)
    PostMessage(0x201, 1, at, tb), PostMessage(0x202, 0, at, tb)
    Sleep(120)
}

; ---- toolbar ----
Check("toolbar is dark", Px(tb.Hwnd, 395, 5), DarkTheme.Colors["Header"])
Check("toggle item starts checked", tb.IsItemChecked(wrap), 1)
for id in [new, wrap, off, tip]
    ClickItem(id)
got := ""
for id in clicks
    got .= (A_Index > 1 ? " " : "") id
Check("clicks reach the callbacks, except the disabled item", got, new " " wrap " " tip)
Check("a click unchecks the toggle item", tb.IsItemChecked(wrap), 0)
tb.SetItemEnabled(off), ClickItem(off)
Check("SetItemEnabled makes an item clickable", clicks[clicks.Length], off)

; ---- IP address ----
Check("IP address starts with its value", ip.Address, "10.20.30.40")
ip.Address := "255.0.0.1"
Check("IP address can be set", ip.Address, "255.0.0.1")
ip.Address := ""
Check("IP address can be cleared", ip.Address, "")
for bad in ["1.2.3", "1.2.3.256", "a.b.c.d", "1.2.3.4.5"] {
    threw := false
    try ip.Address := bad
    catch ValueError
        threw := true
    Check("IP address rejects " bad, threw)
}
Check("IP address is dark", Px(ip.Hwnd, 3, 3), DarkTheme.Colors["Controls"])
fields := _DarkIPAddress._Fields(ip.Hwnd)
Check("IP address has four fields", fields.Length, 4)
client := DM_RECT(), DllCall("GetClientRect", "Ptr", ip.Hwnd, "Ptr", client)
Check("IP address fields are centred", Abs(fields[1].rc.top + fields[1].rc.bottom - client.bottom) <= 1)
ip.Enabled := false
Check("disabled IP address uses the disabled colour", Px(ip.Hwnd, 3, 3), DarkTheme.Colors["DisabledBg"])
ip.Enabled := true

; ---- palette and clean-up ----
DarkTheme.ApplyPreset("Light")
Check("toolbar follows the Light preset", Px(tb.Hwnd, 395, 5), DarkTheme.Colors["Header"])
Check("IP address follows the Light preset", Px(ip.Hwnd, 3, 3), DarkTheme.Colors["Controls"])
hwnd := tb.Hwnd
app.Destroy()
Check("closing the window removes every subclass", WaitFor(() => Subclass.Count = subclassesBefore))
Check("toolbar callbacks and icons are freed", _DarkToolbar._callbacks.Count + _DarkToolbar._imageLists.Count, 0)
Check("parent keeps no toolbar handler", DarkWindowProc.ChildOf(hwnd), 0)
Finish()
