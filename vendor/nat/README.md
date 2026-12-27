# NAT Minimal 0.6.0

Experimental clean-room Ada 2012 GUI toolkit with a standard-library-only default mock backend and native GTK3 and wxWidgets backends. The mock backend has no visible window. The versioned sections below retain the project's implementation history; see the NAT 0.6.0 section for the current verification status.

```sh
gprbuild -p -P nat.gpr
./bin/hello
./bin/test_lifetime
```

Public widgets are limited controlled objects. Core lifetime tracks object identities by address (never dereferenced) and native handles in a vector; absence of a bound identity represents Unbound. Parent-child relationships are tracked by stable Ada object addresses. This is a deliberately small prototype, not a final intrusive tree design. All object operations and finalization must occur on the session owner task. Lifecycle operations reject reentrant mutation. Backend Create must roll back on failure; failed Destroy must leave its handle valid for retry. A failed parent destruction may already have removed children. Automatic Finalize uses Destroy. Backend cleanup during finalization must succeed; failure at scope exit can leave an invalid registry address and continued GUI use is unsupported. Explicit Destroy failures remain retryable. The registry assumes stable addresses of tagged by-reference objects and normal finalization; do not override Finalize without ensuring NAT's cleanup runs. Audit the backend contract and conformance coverage before adding further native backends.

Run `./tests/run.sh` to test with assertions enabled and disabled. Mock faults are one-shot and internal to the test backend.

## Local IMO redraw batching extension

An already shown `NAT.Windows.Window_Type` offers `Begin_Update` and
`End_Update` for short synchronous batches of visual changes. Pair calls even
when an exception occurs; nested batches are supported. The wxWidgets port uses
its portable `wxWindowUpdateLocker`, and the GTK/mock ports may ignore the
visual hint. No native handles are exposed. A live window with outstanding
locks releases them on destruction. Do not keep a batch open across a modal
dialog or event-loop iteration. This extension belongs to the bundled IMO
snapshot, not the pinned upstream commit; native verification is pending.

## Events (experimental)
Override `NAT.Buttons.On_Click` on a derived button. Mock clicks dispatch synchronously on the owner task. Core-issued event identities are never reused across incarnations or sessions; stale events are ignored even when backend handles are reused. The internal address conversion is valid only for live, normally finalized tagged objects. Handler exceptions propagate in the mock; native adapters contain application callback exceptions at foreign boundaries. Nested dispatch and application destruction during dispatch or Run are rejected.

## wxWidgets backend (experimental)
On Debian/Ubuntu install `g++ libwxgtk3.2-dev` and run `./build-wx.sh`, then `./bin/hello` or `./bin/test_native_events`. The mock remains the default. Native builds require the GUI owner to be the process main thread. Closing a frame hides it and exits the loop when no visible frames remain; explicit Ada destruction releases resources. Button clicks are queued by event identity; handler exceptions are captured at the C boundary and re-raised after Run. Native cleanup and repeated initialization require platform testing. Shared build directories are retained; the build scripts force recompilation.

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
