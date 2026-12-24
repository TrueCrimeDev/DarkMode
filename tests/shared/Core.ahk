; Every standard control: created, dark, follows the palette, still works,
; cleans up. Runs against whichever build the including file chose.

DARK := 100, LIGHT := 150  ; brightness limits, 0 to 255
subclassesBefore := Subclass.Count

; ---- every control is dark, then follows the Light preset ----
app := DarkGui(, "Core test")
app.SetFont("s10", "Segoe UI")
ctrls := Map()
ctrls["Text"]         := app.Add("Text", "x10 y10 w180", "Text")
ctrls["Edit"]         := app.Add("Edit", "x10 y40 w180 h26", "Edit")
ctrls["Button"]       := app.Add("Button", "x10 y76 w180 h30", "Button")
ctrls["CheckBox"]     := app.Add("CheckBox", "x10 y114 w180", "CheckBox")
ctrls["Radio"]        := app.Add("Radio", "x10 y142 w180", "Radio")
ctrls["DropDownList"] := app.Add("DropDownList", "x10 y170 w180 Choose1", ["One", "Two", "Three"])
ctrls["ComboBox"]     := app.Add("ComboBox", "x10 y204 w180 Choose1", ["One", "Two"])
ctrls["Slider"]       := app.Add("Slider", "x10 y240 w180 h30", 40)
ctrls["Hotkey"]       := app.Add("Hotkey", "x10 y310 w180 h26")
ctrls["DateTime"]     := app.Add("DateTime", "x10 y346 w180 h26")
ctrls["ListBox"]      := app.Add("ListBox", "x210 y10 w180 h90", ["One", "Two", "Three"])
ctrls["ListView"]     := app.Add("ListView", "x210 y110 w180 h110", ["Name", "Size"])
ctrls["TreeView"]     := app.Add("TreeView", "x210 y230 w180 h90")
ctrls["GroupBox"]     := app.Add("GroupBox", "x210 y330 w180 h70", "GroupBox")
ctrls["Tab3"]         := app.Add("Tab3", "x410 y10 w200 h120", ["First", "Second"])
ctrls["Tab3"].UseTab()
ctrls["MonthCal"]     := app.Add("MonthCal", "x410 y140")
ctrls["StatusBar"]    := app.Add("StatusBar", , "StatusBar")
ctrls["icon button"]    := app.AddIconButton("x630 y10 w180 h30", "Icon", "shell32.dll,4")
ctrls["split button"]   := app.AddSplitButton("x630 y50 w180 h30", "Split", (*) => 0)
ctrls["toggle button"]  := app.AddToggleButton("x630 y90 w180 h30", "Toggle")
ctrls["flat button"]    := app.AddFlatButton("x630 y130 w180 h30", "Flat")
ctrls["command link"]   := app.AddCommandLink("x630 y170 w180 h60", "Command", "Description")
progress := app.Add("Progress", "x10 y280 w180 h20", 10)
app.Show("w830")

for name, ctrl in ctrls {
    b := Brightness(ctrl.Hwnd)
    Check(name " is dark", b >= 0 && b < DARK ? "dark" : "brightness " b, "dark")
}
; Asked, not painted: Wine cannot turn its light theme off, which hides both.
TroughColor() => DarkTheme.BGRtoRGB(SendMessage(0x40E, 0, 0, progress))  ; PBM_GETBKCOLOR
Check("Progress has a dark trough", TroughColor(), DarkTheme.Colors["Controls"])
DarkTheme.ApplyPreset("Light")
Check("Progress follows the Light preset", TroughColor(), DarkTheme.Colors["Controls"])
for name, ctrl in ctrls {
    b := Brightness(ctrl.Hwnd)
    Check(name " follows the Light preset", b > LIGHT ? "light" : "brightness " b, "light")
}
for name in DarkTheme.Presets {
    DarkTheme.ApplyPreset(name)
    Check("preset " name " colours the window and the Edit"
        , Format("{:06X} {:06X}", Px(app.Hwnd, 2, 2), Px(ctrls["Edit"].Hwnd, 150, 10))
        , Format("{:06X} {:06X}", DarkTheme.Colors["Background"], DarkTheme.Colors["Controls"]))
}
DarkTheme.ApplyPreset("Default")

; ---- controls still do their job ----
events := []
ctrls["Button"].OnEvent("Click", (*) => events.Push("click"))
SendMessage(0xF5, 0, 0, ctrls["Button"])  ; BM_CLICK
Check("Button click reaches its callback", WaitFor(() => events.Length = 1))
SendMessage(0xF5, 0, 0, ctrls["CheckBox"])
Check("CheckBox toggles when clicked", ctrls["CheckBox"].Value, 1)
SendMessage(0xF5, 0, 0, ctrls["Radio"])
Check("Radio selects when clicked", ctrls["Radio"].Value, 1)
ctrls["Edit"].Value := "changed"
Check("Edit keeps its text", ctrls["Edit"].Value, "changed")
ctrls["DropDownList"].Choose(2)
Check("DropDownList selects", ctrls["DropDownList"].Text, "Two")
ctrls["Slider"].Value := 75
Check("Slider moves", ctrls["Slider"].Value, 75)
ctrls["ListView"].Add(, "Row", "1 KB")
Check("ListView holds a row", ctrls["ListView"].GetText(1, 2), "1 KB")
node := ctrls["TreeView"].Add("Node")
Check("TreeView holds a node", ctrls["TreeView"].GetText(node), "Node")
ctrls["Tab3"].Choose(2)
Check("Tab3 changes page", ctrls["Tab3"].Text, "Second")
ctrls["Edit"].Enabled := false
Check("disabled Edit uses the disabled colour", Px(ctrls["Edit"].Hwnd, 150, 10), DarkTheme.Colors["DisabledBg"])
app.Destroy()
Check("closing the window removes every subclass", WaitFor(() => Subclass.Count = subclassesBefore))

; ---- an existing plain Gui ----
plain := Gui(, "Attach test")
ed := plain.Add("Edit", "x10 y10 w180 h26", "plain")
plain.Show("w200 h80")
Check("plain Gui starts light", Brightness(ed.Hwnd) > LIGHT)
DarkGui.Attach(plain)
Check("Attach makes it dark", Brightness(ed.Hwnd) < DARK)
later := plain.Add("Edit", "x10 y44 w180 h26", "later")
Check("a control added after Attach is dark", Brightness(later.Hwnd) < DARK)
DarkGui.Detach(plain)
Check("Detach hands it back", Brightness(ed.Hwnd) > LIGHT)
plain.Destroy()

; ---- one line for the whole script ----
DarkGui.Global(true, false)
g := Gui(, "Global test"), ed := g.Add("Edit", "x10 y10 w180 h26", "global"), g.Show("w200 h50")
Check("Global makes a plain Gui dark", Brightness(ed.Hwnd) < DARK)
g.Destroy()
DarkGui.Global(false, false)
g := Gui(, "Global off"), ed := g.Add("Edit", "x10 y10 w180 h26", "stock"), g.Show("w200 h50")
Check("Global(false) leaves new windows stock", Brightness(ed.Hwnd) > LIGHT)
g.Destroy()

; ---- repeated use ----
loop 10 {
    g := DarkGui(, "Cycle " A_Index)
    for kind in ["Edit", "Button", "CheckBox", "ListView", "Slider"]
        g.Add(kind, , kind = "ListView" ? ["A"] : kind = "Slider" ? 5 : kind)
    g.Show("NoActivate"), g.Destroy()
}
Check("10 windows opened and closed leave nothing behind", WaitFor(() => Subclass.Count = subclassesBefore))

; Asked, never shown: Wine's Link control deletes the brush its parent answers
; with, which would spoil the checks that follow. Windows does not.
g := DarkGui(, "Link test")
link := g.Add("Link", "w180", '<a href="#">Link</a>')
dc := DllCall("GetDC", "Ptr", link.Hwnd, "Ptr")
brush := SendMessage(0x138, dc, link.Hwnd, g)  ; WM_CTLCOLORSTATIC
DllCall("ReleaseDC", "Ptr", link.Hwnd, "Ptr", dc)
Check("Link gets the dark window brush", brush, DarkTheme.GetBrush("Background"))
g.Destroy()
Finish()
