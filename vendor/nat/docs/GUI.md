# NAT.GUI

NAT.GUI is a native Ada 2012 GUI library with a typed object API and
compile-time-selected backends. GUI application code uses the same public
widget packages on the supported platforms. The Mock backend has no
visible interface; the browser backend is an experimental, single-user
adapter over NAT.Web.

## Build and examples

Run from the repository root:

```sh
gprbuild -p -P nat_gui.gpr
./tests/gui/run.sh
./build-gtk.sh
./bin/preview
./build-wx.sh
./bin/preview
gprbuild -p -P nat_gui_web.gpr
./bin/web/preview
```

On Debian/Ubuntu, install GNAT, GPRbuild and the selected toolkit's
development packages: `libgtk-3-dev pkg-config` for GTK3; `g++
libwxgtk3.2-dev libgtk-3-dev pkg-config` for wxWidgets. Native GUI requires
a graphical display and the main OS thread. The browser preview opens
a local HTTP listener at `http://127.0.0.1:8088/`.

On Windows x64, from CMD:

```bat
build-win32.bat
tests\gui\run-win32.bat
bin\win32\preview.exe
bin\win32\tabs.exe
bin\win32\dialogs.exe
```

The batch build finds GPRbuild on PATH, via MSYS2 UCRT64 or through
`NAT_TOOLCHAIN` (the toolchain bin directory). The Windows GUI uses Unicode
Win32/GDI and has no C/C++ shim.

## Backend selection

The `NAT_BACKEND` GPR scenario selects `mock`, `gtk`, `wxwidgets` or
`win32` in `nat_gui.gpr`. The browser backend has a separate project,
`nat_gui_web.gpr`, so desktop builds do not import networking or HTTP.
The single private spec `nat-gui-backend.ads` defines the object contract;
`NAT.GUI.Backend.Selected` is a backend-local package renaming, not a
runtime selector.

| Backend | Implementation |
| --- | --- |
| Mock | Ada-only test double |
| GTK | Native GTK3 controls through direct Ada C imports |
| wxWidgets | Native wx controls through a C++ adapter |
| Win32 | Native Unicode Windows controls, GDI and common dialogs |
| Web | HTML rendered from backend-owned widget state over NAT.Web |

The browser adapter is loopback-only by default, serves one application
session and is not an authenticated or TLS-enabled Internet server.
Standard confirmations and custom modal forms use an HTML dialog over the
visible, dimmed application while it waits synchronously. Native file selection
is unavailable in this adapter. Platform-specific
capabilities and native appearance can differ; verify the selected backend.

## Application and ownership

```ada
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;

procedure Main is
   App    : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel  : NAT.GUI.Panels.Panel_Type;
   Button : NAT.GUI.Buttons.Button_Type;
begin
   App.Create;
   Window.Create (App, "NAT", 800, 600);
   Panel.Create (Window);
   Button.Create (Panel, "Hello Ada");
   Window.Show;
   App.Run;
end Main;
```

Public widgets are limited controlled objects. Each wrapper owns a typed
binding and its class-wide backend object. Destroying a parent releases
its descendants; Finalize also frees the binding. Closing an ordinary
native window hides it without destroying the wrapper. Application.Run
returns when no windows remain visible or Application.Stop requests exit.
Stop preserves ordinary windows and their visibility and permits another
Run. A nested active modal is cancelled. Only Destroy or finalization
releases application resources. All creation, GUI operations and
finalization occur on the session owner task.

Override On_Click, On_Change, On_Select or On_Activate on the corresponding
derived widget to handle user events. Native callbacks are deferred and
use non-reused event identities. Mock user-event injection dispatches
synchronously. Stale events are ignored, programmatic initialization and
setters do not generate user change events, and callback exceptions do not
cross foreign ABI boundaries. See [GUI_DESIGN.md](GUI_DESIGN.md).

## Widgets

| Public package | Purpose |
| --- | --- |
| NAT.GUI.Application | Create, Run, Stop, Destroy |
| NAT.GUI.Windows | Top-level windows and redraw batching |
| NAT.GUI.Panels | Content containers and layout |
| NAT.GUI.Buttons | Buttons, On_Click and PNG icons |
| NAT.GUI.Labels | Plain UTF-8 text, Set_Text and Get_Text |
| NAT.GUI.Entries | Text input, Set_Text, Get_Text, On_Change |
| NAT.GUI.Checkboxes | Boolean state, Set_Checked, Is_Checked, On_Change |
| NAT.GUI.Selectors | Single-selection item list |
| NAT.GUI.Tables | Multi-column table and positional rows |
| NAT.GUI.Menus | Menu bars, menus, menu items and separators |
| NAT.GUI.Tabs | Tab bars and independent content pages |
| NAT.GUI.Dialogs | Native standard dialogs and reusable custom forms |
| NAT.GUI.Layout | Vertical, Horizontal, Grid |
| NAT.GUI.Styles | RGB colors, font weight, text alignment |

Public text is UTF-8 and embedded NUL is rejected. Native widgets keep
their native appearance where supported. No application row IDs or
universal widget model are needed.

### Layout and appearance

Set a container's layout before creating its content children. Grid
placement follows creation order. Native layout metrics may differ.

```ada
Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
Sidebar.Create (Window, Expand => False);
Sidebar.Set_Minimum_Size (240);
Entry_Field.Set_Expansion (Horizontal => True, Vertical => False);
Heading.Set_Text_Alignment (NAT.GUI.Styles.Center);
Heading.Set_Font_Size (18);
Heading.Set_Font_Weight (NAT.GUI.Styles.Bold);
Entry_Field.Set_Background ((255, 255, 255));
Entry_Field.Set_Foreground ((0, 0, 0));
```

Minimum dimensions are logical pixels; zero requests the native default.
Expansion is a request to the parent layout, not a fixed size. Text
alignment applies to labels and buttons; font size is in points. Each
appearance setter is independent and native themes may limit the result.
Menu bar, menu and menu item styling is not supported. Button.Set_Icon
accepts complete PNG bytes; an empty stream removes the icon. Invalid PNG
raises GUI_Error and preserves the previous icon.

Window.Begin_Update and End_Update are optional nested redraw batches.
Always pair them, including during exception unwinding. They neither
change visibility nor dispatch events. Some backends treat them as no-ops.

### Selectors and tables

Selector item indices start at 1; zero denotes no selection. Create and
Clear leave an empty list. Add_Item preserves the existing selection,
and native user selections dispatch On_Change. An empty browser selector
is disabled. A nonempty browser selector with no selection submits zero.
Invalid browser form values are rejected before updating widget state;
the notice identifies the parameter and reason, with exception details
also written to standard error. Browser events use POST followed by a
303 redirect to the current GET view (except when the application stops).
Refreshing the displayed page does not repeat the event. The browser
suppresses duplicate submissions during navigation and reloads a view
restored from its history cache. Older revisions are still rejected without
dispatching events; a fresh view is returned, never an automatic retry.

```ada
Table.Create (Panel);
Table.Add_Column ("City", 200, Clickable => True);
Table.Add_Column ("Country", 150);
Table.Add_Row ((U ("Berlin"), U ("Germany")));
Table.Add_Row ((U ("Paris"), U ("France")));
Table.Set_Cell (2, 1, "Lyon");
Table.Set_Row_Background (1, (255, 242, 170));
Table.Select_Row (2);
```

Here `U` renames Ada.Strings.Unbounded.To_Unbounded_String. Rows and
columns are 1-based; Selected_Row = 0 denotes no selection. Add columns
to an empty table. Clear preserves columns, and Remove_Row shifts later
indices. Use Row_Count, Column_Count, Get_Cell, Set_Column_Width and
the user events On_Select and On_Activate. A column created with
`Clickable => True` dispatches `On_Column_Click (Item, Column)` with its
one-based index, independently of selection or activation. The application
can sort its own typed records and rebuild the rows. `Set_Column_Title`
changes only the displayed caption (for example to show sort direction).
NAT does not sort cell strings. Direct interactive cell editing,
multiselection and virtualization are not part of this API.

### Menus and tabs

Windows own a menu bar; menu bars own menus; each menu owns its items
and separators. Menus are separate from the window content layout.
Override Menu_Item_Type.On_Activate for user actions.

```ada
Menu_Bar.Create (Window);
File_Menu.Create (Menu_Bar, "File");
Open_Item.Create (File_Menu, "Open");
File_Menu.Add_Separator;
Exit_Item.Create (File_Menu, "Exit");
```

Tab bars own independent content pages. Selection and programmatic
removal are silent; a native selection event dispatches the user callback.

### Dialogs

Standard dialogs are synchronous and take an explicit live window:
Message, Confirm, Open_File, Save_File and Select_Directory. A canceled
file selection returns an empty string. Save confirms an overwrite;
the dialog itself does not write the file.

For the browser adapter, Confirm works during the running application.
The modal dialog provides explicit cancel and accept actions; Escape cancels.
The application remains visible but inert behind the backdrop. While the
dialog is shown, application events are not dispatched. Only a response to the
current dialog revision can accept; stale or malformed responses leave the
dialog pending. Cancel returns False, accept returns True, and closing the
browser without answering does not accept. Reopening the browser displays
the pending dialog. A confirmation before the server runs cancels safely.
Message remains a notice; file selection is not implemented for the browser
adapter. Custom modals render only their own controls in a separate form;
background events and stale forms cannot dispatch. Response buttons and
End_Modal close the dialog; Escape and the close button cancel.

A Dialog_Type is a reusable controlled container. A modal return hides
the dialog without destroying its children. Accepted and Cancelled are
the public result values.

```ada
Dialog.Create (Window, "Person", 420, 230);
Panel.Create (Dialog);
Name.Create (Panel);
Dialog.Add_Button ("OK", NAT.GUI.Dialogs.Accepted);
Dialog.Add_Button ("Cancel", NAT.GUI.Dialogs.Cancelled);
if Dialog.Show_Modal = NAT.GUI.Dialogs.Accepted then
   -- Read the still-live input controls.
   null;
end if;
Dialog.Destroy;
```

End_Modal ends the active custom dialog. Nested modals, nested
Application.Run, destruction of an active modal or its parent, and
modeless Show on a custom dialog are rejected by the core.

## Tests

```sh
./tests/gui/run.sh
./tests/gui/run-gtk.sh
./tests/gui/run-wx.sh
```

On Windows use `tests\gui\run-win32.bat`. The shared suites cover
the backend contract, widget lifetime, exception safety, fault injection,
layouts, selectors, cells, styles, menus, modal dialogs, deferred event
dispatch and repeated create/destroy. The native runners include additional
platform-specific regression tests. Run with both assertion modes.
Use the interactive preview, tabs and dialogs to inspect actual native
mouse/keyboard interaction, Unicode paths and native chooser behavior;
automated event injection does not replace physical interaction tests.
