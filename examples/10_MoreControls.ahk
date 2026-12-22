#Requires AutoHotkey v2.1-alpha.30
#SingleInstance Force
#Include %A_LineFile%\..\..\DarkModeModular_Alpha.ahk

; The controls Gui.Add has no name for: a toolbar and a search box hosted in a
; rebar, a Rich Edit and an IP address field, plus the dark colour and font
; dialogs. These are new, so this example runs on the experimental build.

app := DarkGui("+Resize", "More controls")
app.SetFont("s10", "Segoe UI")

; Children first, then the bar that adopts them.
tools := app.AddToolbar("x0 y0 w330")
tools.AddItem("Font", PickFont, "shell32.dll,38")
tools.AddItem("Colour", PickColour, "shell32.dll,21")
tools.AddSep()
wrapId := tools.AddItem("Wrap", ToggleWrap, , "Check Checked")
offId := tools.AddItem("Offline", , , "Disabled")
search := app.Add("Edit", "x0 y0 w160 h24")
search.SetCue("Find in text")
search.OnEvent("Change", Find)

bar := app.AddReBar("x0 y0 w560")
bar.AddBand(tools)
bar.AddBand(search, "Find", 200)

top := Ceil(bar.BarHeight * 96 / A_ScreenDPI) + 12
notes := app.AddRichEdit("x16 y" top " w528 h190", "A Rich Edit keeps a colour per run of text. Text you colour yourself stays that colour when the palette changes; everything else follows it.")

app.Add("Text", "x16 y" (top + 202) " w90 h26 +0x200", "Server")
ip := app.AddIPAddress("x110 y" (top + 202) " w180 h26", "192.168.1.10")
app.Add("Button", "+Accent x302 y" (top + 200) " w90 h30", "Connect").OnEvent("Click", Connect)
presets := app.Add("DropDownList", "x404 y" (top + 202) " w140 Choose1", ["Default", "OLED", "Slate", "Blue", "Light"])
presets.OnEvent("Change", (*) => (DarkTheme.ApplyPreset(presets.Text), 0))
status := app.Add("StatusBar", , "Ready")

app.OnEvent("Size", (g, minMax, w, h) => (minMax != -1 && bar.Move(0, 0, w), 0))
app.OnEvent("Close", (*) => (ExitApp(), 0))
app.Show("w560")
search.Focus()

PickFont(*) {
    font := DarkDialogs.ChooseFont("s10", "Segoe UI", app)
    if font = ""
        return
    notes.SetFont(font.Options, font.Name)
    status.Text := font.Name ", " font.Size " pt"
}

PickColour(*) {
    colour := DarkDialogs.ChooseColor(DarkTheme.Colors["Accent"], app)
    if colour != ""     ; black is 0, so compare with "" instead of testing for truth
        DarkTheme.SetColor("Accent", colour)
}

ToggleWrap(bar, id) {
    static EM_SETTARGETDEVICE := 0x0448
    SendMessage(EM_SETTARGETDEVICE, 0, bar.IsItemChecked(id) ? 0 : 1, notes)
}

Find(*) {
    static EM_SETSEL := 0x00B1
    pos := search.Value = "" ? 0 : InStr(notes.Text, search.Value)
    SendMessage(EM_SETSEL, pos ? pos - 1 : 0, pos ? pos - 1 + StrLen(search.Value) : 0, notes)
    status.Text := search.Value = "" ? "Ready" : pos ? "Found at " pos : "Not found"
}

Connect(*) {
    status.Text := ip.Address = "" ? "Enter an address first" : "Connecting to " ip.Address
}
