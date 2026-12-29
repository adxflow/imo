# NAT Minimal 0.6.0

Experimental clean-room Ada 2012 GUI toolkit with a standard-library-only default Mock backend and native GTK3, wxWidgets and Windows x64 Win32 backends. The mock backend has no visible window. The versioned sections below retain the project's implementation history. All four adapters share the same object contract; the user verified the three original backends and completed Windows verification of the Win32 adapter before its integration into main.

```sh
gprbuild -p -P nat.gpr
./bin/hello
./bin/test_lifetime
```

Public widgets are limited controlled objects. Each wrapper owns a private typed binding in `NAT.Core.Objects`; the binding owns its class-wide backend object and links directly to the parent and children. Destroy invalidates the wrapper and recursively releases descendants, while Finalize also frees the binding. `NAT.Core.Events` maps non-reused event identities to typed callback targets; `NAT.Core.Session` enforces the owner task. Widget-specific operations belong to the corresponding public package body and delegate directly to the backend contract. There is no global widget registry, address conversion or core widget-kind enumeration. All object operations and finalization must occur on the session owner task. Lifecycle operations reject reentrant mutation. Backend Create rolls back on failure; failed Destroy leaves its backend object alive for retry, although some children may already be destroyed. Failed cleanup at scope exit is unsupported. Do not override Finalize without ensuring NAT's cleanup runs.

Run `./tests/run.sh` to test with assertions enabled and disabled. Mock faults are one-shot and internal to the test backend.

## Backend selection

The common interface remains in `nat-backend.ads`. Concrete implementations are
`NAT.Backend.Mock`, `NAT.Backend.GTK`, `NAT.Backend.WxWidgets` and
`NAT.Backend.Win32`. The
`NAT_BACKEND` scenario variable in `nat.gpr` includes only the selected backend
directory. Its `nat-backend-selected.ads` is a package renaming, for example:

```ada
with NAT.Backend.GTK;
package NAT.Backend.Selected renames NAT.Backend.GTK;
```

There is no `Selected` package body or runtime backend selection.

The single `nat-backend.ads` specification defines 19 limited interfaces:
the independent Driver and an object hierarchy with Object, Widget, Container,
Application, Window, Panel, Button, Label, Entry, Checkbox, Selector, Table,
Menu_Bar, Menu, Menu_Item, Tab_Bar, Tab and Dialog. Typed driver factories
return limited class-wide objects; operations dispatch on those objects.
Menus are objects but not ordinary widgets. Core owns the backend Ada
objects' storage; each adapter owns its platform resources. Native handles
and widget-kind enums remain implementation-local, not part of the shared
contract. Compile-time selection remains unchanged. All 63 contract operations follow
`Object_Operation` naming, with the declaring interface's prefix (e.g.
`Object_Destroy`, `Container_Set_Layout`, `Label_Set_Text`,
`Table_Clear`, `Dialog_Confirm`, `Dialog_Run_Modal` and
`Driver_Set_Event_Callbacks`). The 15 factories keep their existing names,
such as `Label_Create`. The five synchronous standard dialog operations use
the `Dialog_` prefix on the Driver and take an explicit live parent window.
Reusable custom dialogs dispatch on Dialog objects. Inherited operations keep their declaring
interface's prefix. Application-facing names remain unprefixed.

`Backend_Error` is independent of the public `NAT.GUI_Error`; Core translates
native failures at its boundary and preserves application callback exceptions.
The new backend contract also defines layout on every container, optional
redraw batching on windows, minimum sizes, horizontal text alignment and
panel expansion. The public application API additionally provides `Stop`.

All four adapters implement the same contract. A direct, backend-independent test
(`test_backend_contract`) is registered alongside the existing public API tests.
The user verified Mock, GTK3 and wxWidgets in both assertion modes before merging
the object-backend branch; 104 successful test messages and 6000 conformance widget
trees were reported. The Win32 verification is recorded below.

## Win32 (Windows x64)

The native Unicode Win32/GDI implementation is adapted from
`adxflow/imo/vendor/nat/src/backend/win32` (source blob
`f384f9f9ecc79509f0d279aceaf6c9ba71a63e47`). It is now isolated in
`NAT.Backend.Win32`, with the same object interfaces and compile-time selection
as the existing adapters. It does not import NAT.Core, public GUI packages,
or other backends.

Build and test on Windows x64 from CMD:

```bat
build-win32.bat
tests\run-win32.bat
bin\win32\win32_preview.exe
bin\win32\tabs.exe
bin\win32\dialogs.exe
```

The IMO-derived batch build locates GPRbuild via the installed PATH, the
MSYS2 UCRT64 directory (default %SystemDrive%\msys64), or NAT_TOOLCHAIN,
which may be set to a custom Ada toolchain bin directory. The test script
runs with assertions enabled and disabled, including the native selector
and redraw-batching regressions from IMO. The latter uses typed backend
objects because redraw batching is not exposed by the current public
Window API. The preview example exits through Application.Stop.

The separate Win32 build directories are `obj/win32` and `bin/win32`.
Use the Windows batch scripts above for native builds and tests. Run
`bin/win32/hello.exe` or `bin/win32/test_native_events.exe` on a Windows
desktop. For cross-compilation, invoke `gprbuild -f -p -P nat.gpr -XNAT_BACKEND=win32`
directly with an appropriate Windows-target Ada toolchain. Execution requires
a Windows runtime.

Win32 implements the complete object contract: windows, panels, labels,
buttons, entries, checkboxes, selectors, tables, menus, styling, layout,
tabs and reusable custom modal dialogs. Standard dialogs use MessageBoxW
and the native Unicode Windows Common Item Dialog (IFileDialog), including
file open, save with overwrite confirmation and folder selection. These
operations return UTF-8 paths, or an empty string on cancellation; they do
not open, create or modify files. The Common Item Dialog uses the Windows
COM STA and links ole32. There is no C/C++ shim.

Tabs use SysTabControl32 with real child window pages. Programmatic
selection and page removal are silent; native selection changes dispatch
deferred NAT events. Custom dialogs have independent content and response
button layouts, disable other ordinary windows for the modal scope, hide
on completion, preserve widget state, and restore the previous enabled
states. Closing via the title bar or Escape cancels the modal; Stop from
a nested application modal cancels it and preserves ordinary windows.

The Win32 batch test script includes the shared backend contract,
conformance, dialog lifecycle, deferred native queue and dialog widget
integration tests, as well as native Win32 tab visibility/selection and
modal response/Stop/exception regressions. Use the existing interactive
examples to verify real mouse and keyboard interaction and the shell
dialogs: select an existing file, cancel an open dialog, save with a
default name and confirm/decline overwriting an existing file, select a
folder, and exercise a path containing non-ASCII characters. Use a
temporary test file; the dialog itself never writes it. The automated
tests do not open interactive standard dialogs.

Win32 uses the same shared contract, Core and public API as the other
backends. Verification (2026-12-29, 91b4870): the user's Windows test
output confirms the deferred native queue, dialog widget integration, tab
and native modal tests passed, followed by the interactive native event
test (self-destruction, parent destruction and callback exception).
The tabs and dialogs examples ran, and open, save, folder selection and
custom person form returned results. The supplied log is a tail of the
test run, not the complete output for both assertion modes. These results
support integrating Win32 into main. No additional build or tests were
executed during integration; platform-specific rendering differences and
unreported interactive edge cases are not independently certified.

## Application lifecycle

`Application.Create` initializes the session, `Application.Run` enters the
event loop and `Application.Stop` requests its exit after the current callback.
Stop does not destroy or hide ordinary windows; it is harmless on a live
application outside Run and may be called repeatedly. Pending callbacks of
the stopped run are discarded, and a subsequent Run can reuse the same
visible windows. If Stop is called from a nested custom modal, the modal
returns Cancelled without destroying its form. Only Destroy (or finalization)
releases the application resources. The owner-task restriction still applies.

## Events (experimental)
Override `NAT.Buttons.On_Click` on a derived button. Mock clicks dispatch synchronously on the owner task. Core-issued event identities are never reused across incarnations or sessions; stale events are ignored even when backend handles are reused. Event registrations borrow typed references to live tagged objects; destruction unregisters them before finalization. Handler exceptions propagate in the mock; native adapters contain application callback exceptions at foreign boundaries. Nested dispatch and application destruction during dispatch or Run are rejected.

## wxWidgets backend (experimental)
On Debian/Ubuntu install `g++ libwxgtk3.2-dev libgtk-3-dev pkg-config` and run `./build-wx.sh`, then `./bin/hello` or `./bin/test_native_events`. The mock remains the default. Native builds require the GUI owner to be the process main thread. Closing a frame hides it and exits the loop when no visible frames remain; explicit Ada destruction releases resources. Button clicks are queued by event identity; handler exceptions are captured at the C boundary and re-raised after Run. Native cleanup and repeated initialization require platform testing. Shared build directories are retained; the build scripts force recompilation.

## Native hardening tests
Run `./tests/run.sh` for mock tests and `./tests/run-wx.sh` for native conformance in both assertion modes (requires a graphical display). Run `./bin/test_native_events` and follow the prompts for self-destruction, parent destruction and handler exception propagation. For optional diagnostics run `valgrind --leak-check=full ./bin/test_conformance` after the native build; toolkit allocations require separate interpretation. Sanitizer and physical native interaction verification remain outstanding; the native queue-injection tests cover stale-event identities.

## Runtime stability (0.3.2)
The wxWidgets runtime is initialized once per process and cleaned up at normal process exit. NAT application sessions retain independent lifetimes and must use the same native GUI thread. Test with `./tests/run-wx.sh`, then `./bin/test_native_events`. Optional AddressSanitizer build: `./build-wx.sh -XNAT_SANITIZER=address`, then `./bin/test_conformance` and `./bin/test_native_events`. No leak suppressions are applied. Automated deferred event injection is covered by the native queue test; actual native signal delivery remains an interactive test.

## GTK3 backend (0.4.0, experimental)
Install `libgtk-3-dev` and `pkg-config` on Debian/Ubuntu. Run `./tests/run-gtk.sh`, then `./bin/test_native_events`. The backend uses direct Ada C imports, GTK native widgets and a process-wide GTK runtime. GUI use must remain on the main OS thread. Native click delivery is deferred through GLib idle dispatch; events are queued in FIFO order. No GtkAda or C++ dependency is required for this backend.

## Backend hardening (0.4.1)
Both native test scripts exercise deferred FIFO delivery and stale event identities. The internal C test hook injects captured identities into the backend dispatcher, not physical mouse input. GTK runtime reuse checks the Ada owner task; applications must still start GTK on the main OS thread. Conformance now exercises 1000 widget trees over 20 sessions per assertion mode.

## Layout (0.5.0)
`Panel.Set_Layout (NAT.Layout.Vertical, Padding => 16, Spacing => 8)` configures an empty panel. Horizontal and Grid (Columns => 2) are also supported. Grid placement follows creation order. Set layout before creating children. Native layout metrics can differ between toolkits; wx box spacing is implemented as half-spacing item borders. Run the existing test scripts for layout lifecycle checks.

Run `./build-gtk.sh` or `./build-wx.sh`, then `./bin/layout` to view all three layouts. All test sources are in `tests/`.

Layout hardening: horizontal buttons retain their natural height; wxWidgets applies native minimum window size hints and uses directional box spacing. Exact trailing spacing and native widget sizes may still differ between backends.

## NAT 0.5.1 — Labels
`NAT.Labels` provides native labels (`GtkLabel`, `wxStaticText`) with `Create`, `Set_Text`, and `Get_Text`. Run `./bin/labels` after a native build. Label text is plain UTF-8, not markup.

## NAT 0.5.2 — Entries
`NAT.Entries` provides native single-line text input (`GtkEntry`, `wxTextCtrl`). `On_Change` is deferred for user edits; `Create` and `Set_Text` do not emit it. Run `./bin/entries` to try the interactive example.

## NAT 0.5.3 — Checkboxes
Native Boolean controls with `Set_Checked`, `Is_Checked` and deferred user `On_Change`. Programmatic updates do not emit change events. Run `./bin/checkboxes` for the interactive example.

## NAT 0.5.4 — Selectors
`NAT.Selectors` provides native single-selection lists (`GtkComboBoxText`, `wxChoice`) with `Create`, `Add_Item`, `Clear`, `Set_Selected`, `Get_Selected`, and overridable `On_Change`. Indices start at 1; 0 means no selection. Create and Clear leave the list empty; Add_Item preserves the current selection. Invalid indices and embedded NUL characters in text raise `NAT.GUI_Error`. Text is plain UTF-8. Programmatic operations do not emit On_Change; native selection changes use the existing deferred event dispatcher.

Run `./bin/selectors` after a native build. Selector conformance tests are included in the three test scripts. Mock and native queue tests also exercise selector event dispatch. Automated native injection is not physical user interaction.

Verification (94712eb, 2026-12-25): all three test scripts passed on the user's Linux system in both assertion modes (Mock, GTK3, wxWidgets). The user also confirmed the visual selector example works; the specific native backend and separate interactive native event test results were not reported.

## NAT 0.5.5 — Tables

A table is an independent native widget. Create an empty table, add columns, and append rows of literal UTF-8 strings:

```ada
Table.Create (Panel);
Table.Add_Column ("City", 200);
Table.Add_Column ("Country", 150);
Table.Add_Row ((U ("Berlin"), U ("Germany")));
Table.Add_Row ((U ("Paris"), U ("France")));
Table.Set_Cell (2, 1, "Lyon");
Table.Select_Row (2);
```

Here `U` is a rename of `Ada.Strings.Unbounded.To_Unbounded_String`. Row and column indices are 1-based; `Selected_Row = 0` means no selection. There are no application row IDs or public model objects. Use `Row_Count`, `Column_Count`, `Get_Cell`, `Remove_Row`, `Clear` and `Set_Column_Width` as needed. Add columns only when the table is empty. Clear preserves columns, and removing a row shifts subsequent indices; selection follows the surviving item or becomes zero when the selected item is removed. Wrong cell counts, out-of-range indices and embedded NUL characters raise GUI_Error (indices are Positive except selection).

Programmatic changes are silent. Override `On_Select` for native selection changes and `On_Activate` for native row activation (e.g. double-click or Enter). Events are deferred and read current widget state.

The shared interface is declared in `nat-backend.ads` only. GTK3 owns cells in its native GtkListStore/GtkTreeView; wxWidgets uses its wxListCtrl in report mode. There is no shared Ada table model or duplicate cell store. Mock alone holds its own test rows. Sorting, direct interactive cell editing, multi-selection and virtualization are deferred.

Run `./bin/tables` after a native build. The three test scripts cover table CRUD, validation, selection, lifetime and deferred events. Verification: simplified 0.5.5 implementation prepared; compilation, automated tests and visual tests pending (GNAT/gprbuild and native development tools absent in the editing environment). Last verified baseline: 0.5.4.
## NAT 0.5.6 — Menus

`NAT.Menus` contains `Menu_Bar_Type`, `Menu_Type` and `Menu_Item_Type`.

```ada
Menu_Bar.Create (Window);
File_Menu.Create (Menu_Bar, "File");
Open_Item.Create (File_Menu, "Open");
Save_Item.Create (File_Menu, "Save");
File_Menu.Add_Separator;
Exit_Item.Create (File_Menu, "Exit");
Help_Menu.Create (Menu_Bar, "Help");
About_Item.Create (Help_Menu, "About");
```

Derive from `Menu_Item_Type` and override `On_Activate` to handle activation by mouse or keyboard. Each window can have one native menu bar; each menu bar owns its menus, and menus own their items and separators. Destroying a parent destroys its descendants, and a destroyed menu bar can be recreated. The menu bar is separate from the window's content layout. Embedded NUL characters in menu labels raise GUI_Error. Menus are visible through the window and native menu bar rather than individual Show calls.

GTK3 uses GtkMenuBar, GtkMenu and GtkMenuItem; wxWidgets uses wxMenuBar, wxMenu and wxMenuItem. Activation is deferred through the existing core event identities; creating entries and separators emits no callbacks. Submenus, context menus, explicitly configured keyboard shortcuts, checkable items and icons are deferred.

Run `./bin/menus` after a native build. Choose File > Open or Save, Help > About, then File > Exit. All three test scripts include menu lifecycle tests; mock event tests and native deferred queue tests check activation, stale identities and destruction. Compilation and native visual verification are pending on the user's Linux system.

### Table cell readback verification

User logs for b5eb406 confirm Mock and GTK3 passed all automated tests in both assertion modes. wxWidgets compiled but stopped at the table cell-values check. The wxWidgets adapter now retains the original wxString during UTF-8 conversion and copying; this likely fixes the readback issue, but requires verification.

Run `./bin/test_table_cells` after building the chosen backend. The focused test reports the exact table, row, column and expected/actual value on failure, and covers repeated reads, Unicode, empty and long cells, independent tables, editing, removing and clearing rows. It is included in all three test scripts. In `./bin/tables`, click or double-click cells to display their values, or click Read all cells to inspect every value in the terminal.

Verification update (1326072): the user confirmed both native test scripts completed successfully in both assertion modes. The wxWidgets table readback problem is fixed. The wxWidgets run reported non-fatal GTK resize warnings, likely caused by fitting an empty content sizer. The adapter now avoids fitting a frame when either of the sizer's minimum dimensions is non-positive. The native queue test includes an empty-frame Show/Destroy case; rerun the wxWidgets script and check stderr to verify this correction.

Verification update (975c4dc): both wxWidgets assertion-mode runs passed every automated test, including the new empty-window case, with no GTK resize diagnostics in the combined output.


## NAT 0.5.7 — Dialogs

`NAT.Dialogs` provides synchronous native standard dialogs: `Message`, `Confirm`, `Open_File`, `Save_File`, and `Select_Directory`. Confirm is True only for an affirmative response; a cancelled file selection returns an empty String. Save confirms overwriting an existing file.

Custom forms use a limited controlled `Dialog_Type`, which is a container owned by a live window. It supports the existing NAT controls:

```ada
Dialog.Create (Window, "Person", 420, 230);
Panel.Create (Dialog);
Name.Create (Panel);
Dialog.Add_Button ("OK", NAT.Dialogs.Accepted);
Dialog.Add_Button ("Cancel", NAT.Dialogs.Cancelled);

if Dialog.Show_Modal = NAT.Dialogs.Accepted then
   -- Read the still-live input controls.
   null;
end if;
Dialog.Destroy;
```

Only Accepted and Cancelled are public result values. The modal call hides the form on return without destroying its children. `End_Modal` can end the active custom dialog from a child widget handler. `Show_Modal` can run inside an ordinary callback; unrelated outer events are deferred until that callback returns. Nested modals and nested Application.Run, destroying the active modal or its parent, and modeless Show on a custom dialog are rejected.

GTK3 uses GtkMessageDialog/GtkFileChooserNative/GtkDialog; wxWidgets uses wxMessageDialog/wxFileDialog/wxDirDialog/wxDialog. Run `./bin/dialogs` after a native build to try the standard dialogs and form. Automated tests include lifetime checks and modal dispatch/reopen/response checks; mock tests also cover standard return values and scoped callbacks. Native compilation and execution remain pending; shell and ABI-header syntax checks passed in the editing environment.

Verification update (e4a6726): all three test scripts passed in both assertion modes. The user also reports the GTK dialog visual example works. Two GTK compiler warnings in GValue cleanup were addressed by checking the initialized GType directly; a GTK rebuild is needed to verify the warnings are gone.

Visual correction: Confirm now offers only Yes and No on GTK3 and wxWidgets, with No as the default. wxWidgets preserves the frame's current size when applying content minimum-size hints, avoiding clipping caused by fitting the window down to its initial contents. The dialogs example also prints the exact file or directory result to the terminal (or Cancelled). The wx visual fix still requires a native rebuild and interactive verification.

The user subsequently confirmed the corrected dialog example works. The internal modal context now uses explicit Inactive/Standard/Custom/Closing states and caches the owning dialog on each node. Deferred ordinary events are retained in a vector FIFO and replayed in order after the outer handler returns, including events appended during replay. Public API and native adapters are unchanged. Additional mock regression coverage checks FIFO order, inactive dialog isolation and closing-modal guards; rebuild and rerun all three test scripts to verify the refactor.

Dialog integration coverage: the shared `test_dialog_widgets` helper runs through the existing mock modal and native queue tests on all backends. It reuses one `Build_Content (Parent : in out NAT.Containers.Container_Type'Class)` to build the full form in a window and dialog, tests data readback during and after modal acceptance/cancellation, and checks recursive destruction. Look for `Dialog widget integration tests passed` in the test logs. Run `./bin/dialogs` and choose Person form to interact with entries, a selector, a checkbox, a native table, a normal Reset button and OK/Cancel. The updated tests require local GNAT/native verification.

## NAT 0.5.8 — Tabs

Native tab bars and container pages via `NAT.Tabs`, with GTK, wxWidgets and Mock backends. Run `./bin/tabs` after a native build. The wxWidgets checkbox initialization now supplies the label at construction to avoid GTK allocation warnings. Native tabs were visually verified by the user; full regression verification is pending.

## NAT 0.5.9 — Styles

`NAT.Styles` is a specification-only package containing the RGB `Color_Type`
(components 0..255) and `Font_Weight_Type` (Normal, Bold). The four primitive
operations on Widget_Type are inherited by the existing widget types:

```ada
Label.Set_Font_Size (18);
Label.Set_Font_Weight (NAT.Styles.Bold);
Entry_Field.Set_Background ((255, 255, 255));
Entry_Field.Set_Foreground ((0, 0, 0));
```

Font sizes are in typographic points. Without setters the native theme remains
in control. Each setter is independent; specific native themes/controls can
override or ignore requested appearance (e.g. native buttons, tab headers,
selection colors, or non-text containers). The scope and inheritance of
appearance inside compound widgets depend on the native toolkit. Menu bars,
menus and menu items are explicitly unsupported in this milestone and
raise GUI_Error when styled. Invalid or destroyed targets are rejected by the
core. GTK uses replaceable widget-local CSS providers (table styles target the
native view); the providers are removed and their references released on
destruction. wxWidgets uses wxColour and copies/modifies the current wxFont.
The mock keeps style data per handle, removed upon destruction. No new public
widget storage, stylesheet engine, global style manager or layout changes.

Run `./build-gtk.sh` or `./build-wx.sh`, then `./bin/styles`.
The shared `test_styles` exercises repeated setter calls, text preservation,
scope exit, parent destruction, rejected targets and multiple sessions; the
mock fault test also checks combined style values and cleanup. The three
test scripts run the shared test in both assertion modes. These checks are
not proof of identical native rendering; visually verify the example.
Static checks passed (diff, test-script syntax and C/C++ ABI header). The
installed GTK3 runtime also parsed the generated CSS rules and allocated/freed
test providers without a display. Full compilation and NAT runtime tests
remain pending because GNAT/gprbuild and native development tooling are not
installed in the editing environment.

Verification update (0.5.9): the user reported passing all three automated
test scripts in both assertion modes, and working GTK3 and wxWidgets styles
examples. Physical native event tests remain unconfirmed.

## NAT 0.6.0 — Architecture Review

- Keep the existing public API, limited controlled lifetime, single backend
  interface and spec-only NAT.Layout and NAT.Styles packages.
- Resolve live widget nodes once in the core; share handle and text validation.
  All text sent to native controls rejects embedded NUL with GUI_Error.
- Allow ordinary widgets directly in windows on wxWidgets, as already
  supported by the public API and the other backends.
- Replace wxWidgets numeric widget-kind comparisons with named constants
  and an explicit Ada-to-C++ mapping without changing the C ABI.
- Extend existing conformance, label and entry tests for direct window
  children, recursive destruction and invalid text rejection.

Verification (c88a1fd, 2026-12-26): user log nat_tests(1).log contains 92 successful test messages, including all six backend/assertion-mode runs, 6000 conformance widget trees, and no reported build warnings, errors or GTK criticals. Physical native event tests are still unconfirmed.

Final design review:
- Keep the original shared Destroy/Finalize mechanism and stable Ada-address
  ownership tree. Successful backend cleanup during finalization is required;
  the exceptional scope-exit failure case has no automatic recovery mechanism.
- Standardize Create postconditions for Application_Type and Dialog_Type.
- Keep close-as-hide and modal close-as-cancel semantics explicit in DESIGN.md.
  Unexpected external native destruction is not currently supported.
- Retain the existing mock fault tests for explicit destruction failure and
  extend shared conformance with tab selection, invalid index rejection,
  scope exit and child cleanup.

Verification of the final review (e95ed25, 2026-12-26): user log
nat_tests(2).log contains 98 successful test messages across all six
backend/assertion-mode runs, including the new tab lifetime test in each
configuration and 6000 conformance widget trees. No compiler warnings,
errors or GTK criticals were reported. Physical native event tests remain
unconfirmed. NAT 0.6.0 is ready for merge.

## Portable layout and presentation extensions

The public API now exposes capabilities already present in the object backend
contract. No backend interface, runtime selection or application-specific
dependency was added.

```ada
Sidebar.Create (Window, Expand => False);
Sidebar.Set_Minimum_Size (240);
Navigation.Set_Text_Alignment (NAT.Styles.Left);
Heading.Set_Text_Alignment (NAT.Styles.Center);
Navigation.Set_Minimum_Size (0, 32);

-- For an already visible window:
Window.Begin_Update;
begin
   -- Rebuild or update content.
   null;
exception
   when others =>
      Window.End_Update;
      raise;
end;
Window.End_Update;
```

- Panel expansion defaults to True; False prevents extra growth along the
  parent box layout's main axis. Grid placement is unchanged.
- Minimum dimensions use logical pixels; zero restores the native default.
  This applies to widgets, not menus or menu items.
- Labels and buttons support Left, Center and Right text alignment.
- Redraw batches can be nested and must be paired even on error. They do
  not change window visibility or dispatch events. Win32 and wxWidgets
  batch native redraws; GTK3 and Mock may treat them as no-ops.
- GTK panels use a native drawable event box for explicit background colors.
  wxWidgets recalculates text geometry after text and font changes, preserves
  requested minimum sizes across layouts, and lets grid columns grow.
  On wxGTK3 text alignment is applied to the underlying native labels.
  The shared `wx-env.sh` obtains wx-config flags and, only on wxGTK3,
  GTK3 flags through pkg-config.
- Toolkit-specific CSS and alternate menu-bar placement are deliberately
  not part of this portable API. Native themes may still limit appearance.

Tests: existing `test_styles` and `test_layout` exercise the public API.
`tests/run-wx.sh` also builds and runs a native C++ regression for changing
label geometry, sidebar width and nested redraw batches. The styles example
demonstrates the new operations. Source changes and script syntax were
reviewed; compilation, automated tests and visual verification are pending.

### Win32 minimum-size hardening

Explicit minima propagate through nested containers, box layouts and equal
grid cells. Win32 grows a normal window (or dialog) when necessary, and
supplies client-size-derived native tracking limits via WM_GETMINMAXINFO.
Live minimum-size changes re-layout the visible owner; a redraw batch defers
this until the outer End_Update. Zero removes the corresponding explicit
limit without shrinking the frame. Minimized/maximized windows are not
forcibly resized; when the available area is insufficient, content may be
clipped rather than violate a requested layout-cell minimum. Native selector
closed-field height remains governed by the native combo box.

`tests/run-win32.bat` includes `test_win32_minimum_sizes` to check actual HWND
geometry, tracking limits, live changes, nested batches and reset behavior.
The wxWidgets process shutdown releases remaining redraw lockers before
native runtime cleanup. The single backend contract and public API are
unchanged. Native builds and all test execution remain pending.

## Object Core refactor

The internal core is split into Objects (typed bindings, creation and ownership), Events (dispatch, deferred FIFO and modal state), and Session (task ownership). The existing public declarations, single backend contract and four concrete backends are unchanged. The ownership and event regression tests include sibling detachment/rebinding and duplicate creation with an existing event registration. This refactor has been statically reviewed; compilation and tests have not been run.

## Local IMO integration patch: widget expansion

```ada
Field_Panel.Set_Expansion (Horizontal => True, Vertical => False);
Entry.Set_Expansion (Horizontal => True, Vertical => False);
```

The operation overrides creation defaults on live content widgets, including
Panel.Create's box-axis Expand setting. Growth is a request to the parent
layout, not a fixed dimension; native minimum sizes, shared grid cells and
platform control constraints still apply. Without the setter, existing
layout behavior is retained. Top-level windows and notebook pages remain
natively sized. No user events are emitted by the setter.

GTK maps the request to expand/alignment and box child packing, wxWidgets
to native sizer proportions and flags, Win32 to its layout calculation,
and Mock stores the requested policy. This patch is local to IMO; it has
not been compiled or run.

## Local IMO integration patch: PNG button icons

`Button.Set_Icon (Data)` takes complete PNG bytes, not a file name. Empty
data removes the icon. The setter is silent and leaves button text intact.
The native image is owned by the backend after return. Invalid PNG data is
reported as GUI_Error and must leave the previous icon unchanged. Mock checks
PNG structure and checksums without decoding pixels. The Win32 button
continues using its native BUTTON HWND and existing owner-draw support when
it displays an icon. Regression scenarios are provided but not yet run.
