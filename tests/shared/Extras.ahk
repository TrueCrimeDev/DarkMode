; Everything around the controls: menu bar, tooltips, scrollbar rail, cue text,
; progress states, palette hooks, your own handlers, and monitor scaling.

subclassesBefore := Subclass.Count

; ---- menu bar ----
app := DarkGui("+Resize", "Extras test")
app.SetFont("s10", "Segoe UI")
callbacksBefore := DarkTheme._themeCallbacks.Length
bar := DarkMenuBar(app)
file := bar.AddMenu("File")
file.Item("New", 101, "Ctrl+N").Sep().Item("Exit", 102)
bar.AddMenu("Edit").Item("Copy", 201)
clicks := []
bar.AddToolbarButton("+", "New", (*) => clicks.Push("tool"))
ed := app.Add("Edit", "x10 y70 w200 h26")
lb := app.Add("ListBox", "x10 y110 w200 h100", StrSplit("abcdefghijklmnopqrst"))
rail := DarkScrollbar(app, lb)
prog := app.Add("Progress", "x240 y70 w150 h20", 40)
label := app.Add("Text", "x240 y110 w150 h20", "Label")
lv := app.Add("ListView", "x240 y140 w150 h70 Checked", ["Name"]), lv.Add(, "Row")
app.Show("w420 h230")

Check("menu bar is dark", Px(bar.menuBar.Hwnd, 300, 12), DarkTheme.Colors["Background"])
Check("a menu holds its items", DllCall("GetMenuItemCount", "Ptr", bar.popupMenus["File"]), 3)
commands := []
OnMessage(0x111, (wParam, *) => (wParam > 100 && wParam < 300 && commands.Push(wParam & 0xFFFF), unset))
; An open menu blocks AHK's own timers, so a native one presses Down, Enter.
ticks := 0, openFill := ""
MenuKeys(hwnd, msg, id, time) {
    global ticks += 1
    if ticks = 2
        global openFill := Px(bar.menuItems[1]["label"].Hwnd, 1, 1)
    else if ticks = 3
        PostMessage(0x100, 0x28, 0, app.Hwnd), PostMessage(0x100, 0x0D, 0, app.Hwnd)
    else if ticks > 20
        DllCall("EndMenu")  ; never leave the menu open
}
menuTimer := CallbackCreate(MenuKeys, , 4)
DllCall("SetTimer", "Ptr", app.Hwnd, "Ptr", 77, "UInt", 100, "Ptr", menuTimer)
bar.ShowPopupMenu(bar.popupMenus["File"], 0)
DllCall("KillTimer", "Ptr", app.Hwnd, "Ptr", 77), CallbackFree(menuTimer)
Check("choosing a menu item sends its command", WaitFor(() => commands.Length = 1) ? commands[1] : 0, 101)
ControlClick(bar.toolbarBtns[1]["hit"])
Check("menu bar toolbar button runs its callback", WaitFor(() => clicks.Length = 1))

fileHit := bar.menuItems[1]["hitArea"], fileLabel := bar.menuItems[1]["label"], tool := bar.toolbarBtns[1]["hit"]
; The brightest pixel tells whether a glyph was drawn on the dark fill.
HasGlyph(hwnd, w, h) {
    loop w {
        x := A_Index - 1
        loop h
            if (Px(hwnd, x, A_Index - 1) & 0xFF) > 0x90
                return true
    }
    return false
}
Check("menu label text is visible", HasGlyph(fileLabel.Hwnd, 30, 20))
Check("menu bar toolbar icon is visible", HasGlyph(tool.Hwnd, 20, 20))
; The colour of `ctrl` right after a mouse move over `target`. Read from a second
; WM_MOUSEMOVE handler, which runs right after the menu bar's own: the real pointer
; is elsewhere, so Windows may report "mouse left" before this could look.
ColorOnHover(target, ctrl) {
    color := ""
    Record(*) {
        color := Px(ctrl.Hwnd, 1, 1)
    }
    OnMessage(0x200, Record)
    PostMessage(0x200, 0, 3 << 16 | 3, target)
    WaitFor(() => color != "")
    OnMessage(0x200, Record, 0)
    return color
}
Check("menu label lights up under the mouse", ColorOnHover(fileHit, fileLabel), DarkTheme.Colors["ControlsActive"])
Check("toolbar icon lights up under the mouse", ColorOnHover(tool, tool), DarkTheme.Colors["ControlsActive"])
Check("the highlight moves off the last label", ColorOnHover(tool, fileLabel), DarkTheme.Colors["Background"])
; Sent by hand: Windows sends it by itself only after a real pointer has been there.
WinGetPos(&x, &y, &w, &h, tool), CoordMode("Mouse", "Screen"), MouseGetPos(&mx, &my)
over := mx >= x && mx < x + w && my >= y && my < y + h
PostMessage(0x2A3, 0, 0, tool)  ; WM_MOUSELEAVE
Check("the highlight goes when the mouse leaves", over || WaitFor(() => Px(tool.Hwnd, 1, 1) = DarkTheme.Colors["Background"]))
Check("an open menu's label is highlighted", openFill, DarkTheme.Colors["Accent"])

; ---- scrollbar rail, cue text, progress, checkboxes, label colour ----
SendMessage(0x197, 8, 0, lb)  ; LB_SETTOPINDEX
Check("scrollbar rail follows the list", WaitFor(() => rail.GetThumbRect().top > 0))
Check("scrollbar rail is dark", Brightness(rail.ctrl.Hwnd) < 100)
ed.SetCue("Search")
cue := Buffer(64, 0), SendMessage(0x1502, cue.Ptr, 32, ed)  ; EM_GETCUEBANNER
Check("SetCue sets the hint text", StrGet(cue), "Search")
BarColor() => DarkTheme.BGRtoRGB(SendMessage(0x40F, 0, 0, prog))  ; PBM_GETBARCOLOR
prog.SetState("error"), Check("Progress error state", BarColor(), DarkTheme.Colors["Error"])
prog.SetState("normal"), Check("Progress normal state", BarColor(), DarkTheme.Colors["Accent"])
prog.SetMarquee(), prog.SetMarquee(false)
Check("Progress keeps its value after marquee", prog.Value, 40)
lv.Modify(1, "Check")
Check("ListView checkbox can be ticked", lv.GetNext(0, "Checked"), 1)
label.SetBackColor("Error")
Check("Text takes a palette colour", Px(label.Hwnd, 140, 10), DarkTheme.Colors["Error"])

; ---- tooltips ----
ToolTip("plain"), tip := WinWait("ahk_class tooltips_class32 ahk_pid " ProcessExist(), , 3)
Check("ApplyAll finds the script's tooltips", DarkToolTip.ApplyAll() >= 1), ToolTip()
tip := DarkToolTip.Show("dark tip", 0)
Check("DarkToolTip.Show uses the palette", DarkTheme.BGRtoRGB(SendMessage(0x416, 0, 0, tip)), DarkTheme.Colors["Controls"])  ; TTM_GETTIPBKCOLOR
DarkToolTip.Hide()
Check("DarkToolTip.Hide removes it", DllCall("IsWindow", "Ptr", tip), 0)

; ---- palette hooks ----
changes := []
OnTheme(colors) => changes.Push(colors["Background"])
DarkTheme.OnThemeChanged(OnTheme)
DarkTheme.ApplyPreset("Slate")
Check("OnThemeChanged runs on a preset change", changes.Length, 1)
Check("menu bar follows the preset", Px(bar.menuBar.Hwnd, 300, 12), DarkTheme.Colors["Background"])
Check("menu labels follow the preset", Px(fileLabel.Hwnd, 1, 1), DarkTheme.Colors["Background"])
Check("menu bar toolbar follows the preset", Px(tool.Hwnd, 1, 1), DarkTheme.Colors["Background"])
DarkTheme.OffThemeChanged(OnTheme), DarkTheme.ApplyPreset("Default")
Check("OffThemeChanged stops it", changes.Length, 1)
seen := []
DarkTheme.FollowSystem((light) => seen.Push(light))
Check("FollowSystem reports the system setting", seen.Length ? seen[1] = DarkTheme.SystemUsesLight() : 0)
DarkTheme.UnfollowSystem()
DarkTheme.DefineColor("TestKey", 0x112233, 0xDDEEFF)
DarkTheme.ApplyPreset("Light"), got := DarkTheme.Colors["TestKey"], DarkTheme.ApplyPreset("Default")
Check("DefineColor adds a colour every preset knows", Format("{:06X} {:06X}", got, DarkTheme.Colors["TestKey"]), "DDEEFF 112233")

app.Destroy()
Check("closing the window frees the menu bar and rail", WaitFor(() => Subclass.Count = subclassesBefore
    && DarkScrollbar.Instances.Count = 0 && DarkTheme._themeCallbacks.Length = callbacksBefore))

app := DarkGui(, "Menu bar options")
bar := DarkMenuBar(app, Map("menuBarBg", 0x203040, "menuBarText", 0xFF8000, "showToolbar", false)), bar.AddMenu("WWW")
app.Show("w200 h60"), DarkTheme.ApplyPreset("Slate"), label := bar.menuItems[1]["label"]
orange := false
loop 40
    orange := orange || Px(label.Hwnd, A_Index, 12) >> 16 > 0xC0
Check("colours you pass in stay", Px(label.Hwnd, 1, 1) = 0x203040 && orange)
DarkTheme.ApplyPreset("Default"), app.Destroy()

; ---- your own control handler ----
class TestHandler {
    static calls := []
    static Apply(owner, ctrl, options := "", content?) => this.calls.Push("apply")
    static Refresh(ctrl) => this.calls.Push("refresh")
}
DarkGui.Register("Custom", TestHandler, "msctls_trackbar32")
app := DarkGui(, "Handler test"), app.Add("Custom", "Classmsctls_trackbar32 w100 h30"), app.Show("w140 h50")
DarkTheme.ApplyPreset("Default")
got := ""
for call in TestHandler.calls
    got .= call " "
Check("a registered handler is applied, then refreshed", InStr(got, "apply refresh") = 1)
app.Destroy()

; ---- a move to a monitor with 150% of this one's scaling ----
ScaleUp(window, ctrl) {
    WinGetPos(&x, &y, &w, &h, window)
    rc := Buffer(16)
    NumPut("Int", x, "Int", y, "Int", x + w * 3 // 2, "Int", y + h * 3 // 2, rc)
    dpi := A_ScreenDPI * 3 // 2
    SendMessage(0x2E0, dpi << 16 | dpi, rc.Ptr, window)  ; WM_DPICHANGED
    WinGetPos(, , &w, &h, window), WinGetPos(&cx, &cy, &cw, &ch, ctrl)
    lf := Buffer(92, 0)
    DllCall("GetObjectW", "Ptr", SendMessage(0x31, 0, 0, ctrl), "Int", 92, "Ptr", lf)  ; WM_GETFONT
    return Format("window {}x{} control {}x{} at {},{} font {}", w, h, cw, ch, cx - x, cy - y, NumGet(lf, "Int"))
}
results := Map()
for kind in ["plain", "dark", "attached"] {
    g := kind = "dark" ? DarkGui(, "Scaling") : Gui(, "Scaling")
    g.SetFont("s10", "Segoe UI")
    b := g.Add("Button", "x20 y20 w100 h30", "Button")
    if kind = "attached"
        DarkGui.Attach(g)
    if kind = "dark"
        g.OnDpiChanged((hwnd, dpi, rc) => results["callback"] := dpi)
    g.Show("x50 y50 w200 h80"), results[kind] := ScaleUp(g, b), g.Destroy()
}
Check("a DarkGui rescales like a plain Gui", results["dark"], results["plain"])
Check("an attached Gui rescales like a plain Gui", results["attached"], results["plain"])
Check("OnDpiChanged reports the new DPI", results.Get("callback", 0), A_ScreenDPI * 3 // 2)
Check("everything is cleaned up", WaitFor(() => Subclass.Count = subclassesBefore))
Finish()
