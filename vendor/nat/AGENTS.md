# NAT — Agent and contributor guide

## Project and current status

NAT (Native Ada Application Toolkit), repository adxflow/nat, local checkout nat-minimal, is an experimental clean-room Ada-native GUI toolkit. Current milestone: 0.6.0 Architecture Review (2026-12-26), verified for merge. The 0.5.9 Styles implementation was merged after the user reported all three automated test suites passing in both assertion modes, and working GTK3 and wxWidgets visual examples. User log nat_tests(1).log verifies all three test scripts in both assertion modes at c88a1fd (92 successful test messages, no reported warnings or errors). User log nat_tests(2).log after e95ed25 confirms all six backend/assertion-mode runs, including the retained Create postconditions and new tab lifetime coverage (98 successful test messages, 6000 conformance widget trees, no reported warnings, errors or GTK criticals). Physical native event tests remain unconfirmed. Earlier checkpoint notes below are historical.

## Design principles

- Ada 2012, idiomatic tagged types, limited controlled objects, simple object-oriented public API.
- Keep public widget API, core lifecycle/event management and backend adapters separate.
- Keep the mock backend as the default; GTK3 and wxWidgets are native alternatives.
- Use native controls and native layout rather than custom drawing. Exact native metrics may differ.
- Avoid speculative abstractions, unnecessary refactoring and unrelated changes.
- Prefer overridable event methods over application-side callback pointer plumbing.
- Programmatic initialization and setters must not emit user change events.
- Keep public behavior consistent across all three backends.
- Extend existing contracts and tests when adding widgets; do not bypass the core.

## Lifecycle and event invariants

Public widgets are limited controlled objects. Core registry tracks stable object addresses as identities (not dereferenced by the lifetime registry) and native handles. Parent-child relationships use stable Ada object addresses. Absence of a bound identity represents Unbound. Preserve the three lifecycle states Unbound, Alive and Destroying. NAT.Containers remains the type-safe parent abstraction. Do not retain active container references across callbacks.

All object operations and finalization occur on the session owner task; native GUI work requires the main OS thread. Reject reentrant lifecycle mutation. Backend Create rolls back on failure. Failed Destroy retains a valid handle for retry; parent destruction may already have removed children. Automatic Finalize uses the same Destroy path; backend cleanup during finalization must succeed. Failure at scope exit can leave an invalid registry address and continued GUI use is unsupported. Do not add a separate retired-resource/session-recovery mechanism.

Event identities are core-issued and never reused across incarnations or sessions. Ignore stale events even when native handles are reused. Only dispatch to live objects. Reject nested dispatch and application destruction during dispatch or Run. Mock button clicks dispatch synchronously; native events are deferred in FIFO order. Exceptions must not cross foreign callback boundaries; capture and re-raise after Run as appropriate. Preserve self-destruction and parent-destruction behavior during handlers.

## Implementation history

| Version | Milestone |
| --- | --- |
| 0.1.x | Minimal lifetime prototype, mock backend, controlled objects and failure handling |
| 0.3.x | Event identities, overridable On_Click, wxWidgets native backend and conformance tests |
| 0.3.2 | Process-wide wx runtime, independent NAT sessions, optional AddressSanitizer |
| 0.4.0 | GTK3 backend using direct Ada C imports, GLib idle dispatch, no GtkAda or C++ dependency for GTK |
| 0.4.1 | Native FIFO and stale-event hardening, owner-task checks, stress conformance |
| 0.5.0 | NAT.Layout: Vertical, Horizontal, Grid; padding, spacing, columns |
| 0.5.1 | NAT.Labels: Create, Set_Text, Get_Text |
| 0.5.2 | NAT.Entries: single-line input, deferred user On_Change, silent setters |
| 0.5.3 | NAT.Checkboxes: Set_Checked, Is_Checked, deferred user On_Change, silent setters |
| 0.5.4 | NAT.Selectors: native single-selection list, Add_Item, Clear, Set_Selected, Get_Selected, On_Change (automated tests passed; visual example confirmed) |
| 0.5.5 | NAT.Tables: native multi-column table, positional rows, configurable headers/widths, deferred selection and activation (verification pending) |
| 0.5.6 | NAT.Menus: native menu bars, menus, items, separators, deferred activation (verification pending) |

Layout is configured on an empty panel before children are created. Grid placement follows creation order. Native minimum sizes and spacing can differ. Labels are plain UTF-8, not markup. Native labels use GtkLabel/wxStaticText; entries use GtkEntry/wxTextCtrl; checkboxes use GtkCheckButton/wxCheckBox.

## Roadmap

- [x] 0.5.0 — NAT.Layout
- [x] 0.5.1 — NAT.Labels
- [x] 0.5.2 — NAT.Entries
- [x] 0.5.3 — NAT.Checkboxes (automated tests passed on all backends)
- [x] 0.5.4 — NAT.Selectors (automated tests passed on all backends; visual example confirmed)
- [x] 0.5.5 — NAT.Tables (native automated tests verified on GTK3 and wxWidgets; Mock baseline passed)
- [x] 0.5.6 — NAT.Menus (automated tests passed on all backends; visual example reported working)
- [x] 0.5.7 — NAT.Dialogs (automated tests verified on all three backends; GTK visual example reported working)
- [x] 0.5.8 — NAT.Tabs (merged; visual native examples verified)
- [x] 0.5.9 — NAT.Styles (merged; all three automated test scripts and both native visual examples verified by user)
- [x] 0.6.0 — Architecture Review (all three backends verified in both assertion modes, including tab lifetime)
- [ ] Later — NAT.Toolbars

Do not treat future widget API signatures as finalized. Agree on a small idiomatic API before implementation.

## Build and verification

```sh
gprbuild -p -P nat.gpr
./tests/run.sh
./tests/run-wx.sh
./tests/run-gtk.sh
```

Native dependencies on Debian/Ubuntu: g++ and libwxgtk3.2-dev for wx; libgtk-3-dev and pkg-config for GTK. Native tests require a graphical display. Test scripts exercise assertion-enabled and assertion-disabled builds. Native build scripts force recompilation because build directories are shared.

```sh
./build-gtk.sh
# or ./build-wx.sh
./bin/layout
./bin/labels
./bin/entries
./bin/checkboxes
./bin/selectors
./bin/tables
./bin/menus
./bin/test_native_events
```

Native event injection tests do not replace physical user-interaction tests. Conformance stress tests exercise 1000 widget trees over 20 sessions per assertion mode. Optional wx ASan: ./build-wx.sh -XNAT_SANITIZER=address. Optional Valgrind: valgrind --leak-check=full ./bin/test_conformance. Interpret toolkit allocations separately.

## Workflow for each milestone

1. Read the current source and existing tests.
2. Agree on minimal public API and event semantics.
3. Implement public API, core and all backend adapters consistently.
4. Add automated conformance coverage and a small interactive example.
5. Run available tests; distinguish executed tests from pending local/native tests.
6. Update README and this guide with actual implementation and verification status.
7. Commit the agreed changes with a descriptive message; report the actual commit result.

Next action: agree on the next small milestone. Preserve all existing lifecycle and event guarantees; physical native event tests remain outstanding.

## Previous chat checkpoint (2026-12-25)

The last development session reached 0.5.3. The user pulled the checkbox implementation and ran the test scripts. wxWidgets tests passed; Mock and GTK compilation failed with Ada "overriding ... too late" errors. The proposed correction moves the overriding Set_Checked and Is_Checked declarations before type freezing in the Mock and GTK implementations. The corrected build has not yet been confirmed by the user. Verify the current source and rerun all three test scripts before marking 0.5.3 verified or starting 0.5.4.

Checkbox API agreed in the previous session: Create with Text and Checked (default False), Set_Checked, Is_Checked, overridable On_Change. Set_Checked is silent; only user interaction emits On_Change. Mock stores Boolean state, GTK uses GtkCheckButton, wx uses wxCheckBox.

Preserve test coverage for lifetime, ownership, exceptions, finalization, stress, fault injection, events, conformance, layout, labels, entries and checkboxes. This checkpoint is recovered from the previous chat; the exact correction commit and latest build result remain to be verified.

## Verification update (2026-12-25)
User supplied test logs after pulling 9be287d. All three scripts (run.sh, run-wx.sh, run-gtk.sh) compiled, linked and passed in both assertion modes. Checkbox, entry, label, layout and conformance tests passed on all backends; native deferred queue tests passed on both native backends. Mock lifetime, ownership, exception, finalization, stress, fault injection and event tests passed. This supersedes the earlier pending compiler-fix checkpoint. Interactive native event and visual checkbox tests are not confirmed by these logs. No source changes were made for this documentation update.

## Selector implementation checkpoint (2026-12-25)

Implemented the agreed Selector_Type API: Create, Add_Item, Clear, Set_Selected, Get_Selected and overridable On_Change. Indices are 1-based with 0 for no selection. Add_Item preserves selection, Clear resets it, invalid indices raise GUI_Error without changing state, and embedded NUL characters are rejected. All programmatic operations are silent. Mock stores separate item vectors and selected indices per handle; GTK3 uses GtkComboBoxText; wxWidgets uses wxChoice. The core only validates lifecycle and widget kind, resolves the handle and delegates. Existing native deferred event identities are retained; no redesign of lifecycle or event dispatch.

Added examples/selectors.adb, tests/test_selectors.adb, selector scenarios in the mock event and native queue tests, and integrated the example and tests into nat.gpr and all test scripts. Implementation based on e40c77cf3c1f6072dca1e482825318ef683365ba. The editing environment lacked GNAT/gprbuild and native development libraries. The user's subsequent verification is recorded below.

## Selector verification (2026-12-25)

User supplied Linux test logs after pulling 94712eb. All three scripts (run.sh, run-wx.sh, run-gtk.sh) compiled, linked and passed in both assertion modes (six configurations). Selector, checkbox, entry, label, layout and conformance tests passed on all backends; the native deferred queue tests passed on GTK3 and wxWidgets. Mock lifetime, ownership, exception, finalization, stress, fault injection and event tests passed. Each conformance run exercised 1000 widget trees over 20 sessions. User reported that the visual selector example works; the exact backend was not stated. Separate interactive native event tests were not reported. This completes the planned 0.5.4 automated verification; next milestone is 0.5.5 NAT.Tables.

## Simplified Tables implementation checkpoint (2026-12-25)

The user explicitly chose a standalone, application-independent widget API: Create(Parent), Add_Column, Add_Row(Cells), Remove_Row, Set_Cell, Get_Cell, Clear, Row_Count, Column_Count, Select_Row, Selected_Row, Set_Column_Width and overridable On_Select/On_Activate. There are no application row IDs, public model objects or shared backend cell storage. Row and column indices are 1-based; 0 means no selection. Add_Column requires no rows; Clear preserves columns. Remove_Row shifts later indices and preserves the selected surviving row, or clears selection when the selected row is removed. Core validates arguments without keeping table data. Native selection and activation are deferred through distinct non-reused event identities; programmatic operations are silent.

GTK3 uses GtkTreeView and its GtkListStore directly, recreating the empty store when columns are added. wxWidgets reads/writes its native wxListCtrl; Mock alone stores its own rows in Ada containers. The common backend contract remains grouped by component in nat-backend.ads; the old shared nat-backend.adb model was removed. The existing backend-selection factory and core lifetime structure remain intact.

The generic cities example and table CRUD/validation/lifetime tests were updated, including stale activation identities and native queue tests. GNAT/gprbuild and GTK/wx development tooling are absent in the editing environment, so all three test scripts and visual tests remain pending on the user's system. Sorting, interactive cell editing, multi-selection and virtualization remain outside this milestone.

## Menus implementation checkpoint (2026-12-25)

Implemented the agreed single public package NAT.Menus with Menu_Bar_Type, Menu_Type and Menu_Item_Type. Create uses typed parents (window, menu bar, menu respectively); Add_Separator inserts a native separator owned by the menu; On_Activate is overridable on menu items. One menu bar per window is enforced by the core. Menu labels reject embedded NUL. The existing lifetime tree owns all three object types without making menus general-purpose containers. Separators have no independent Ada handle. Destroying a menu or bar releases descendants first. Menu visibility is governed by the native menu bar, not by individual Show calls.

GTK3 uses GtkMenuBar, GtkMenu and GtkMenuItem with the activate signal. wxWidgets attaches a wxMenuBar directly to wxFrame and uses wxMenu and wxMenuItem, with deferred wxEVT_MENU dispatch. Both capture the existing non-reused activation identity before queuing. Mock remains lightweight. The common backend contract remains in nat-backend.ads with a Menus section. Menu bars are not placed in the normal content layout.

Added examples/menus.adb, tests/test_menus.adb, mock activation/handle-reuse checks and native queue activation/stale-event checks. Integrated the new example and tests into nat.gpr and all test scripts. No submenus, context menus, configurable accelerators, checkable menu items or icons in this milestone. GNAT/gprbuild and native development libraries are absent in the editing environment; compilation, all three automated test scripts and physical menu interaction remain pending.

## Verification and table cell readback correction (2026-12-25)

User-provided logs for b5eb406 show all Mock and GTK3 tests passed in both assertion modes, including the menu tests and (GTK3) native deferred queue tests. wxWidgets compiled and linked but its first assertion-mode run stopped in test_tables with PROGRAM_ERROR: cell values; its later menu and native queue tests were not reached. The user reports that the menu works visually, but did not specify the backend.

The likely defect is the wxWidgets C++ binding's GetItemText(row, column).ToUTF8() expression: the temporary wxString can die before the UTF-8 bytes are copied. The correction retains a named wxString until the byte copy has completed, following the existing entry readback implementation. No public API or table storage changes. This diagnosis and correction still require compilation and test execution with wxWidgets.

Added tests/test_table_cells.adb to isolate exact readback across two native tables, multiple columns and rows, empty/UTF-8/long values, repeated reads, edits, removal and clear/refill. Failures report table, row, column, expected and actual contents and lengths. Integrated the new regression test into all three test scripts before test_tables. The visual tables example now displays selected/activated cell contents and provides a Read all cells button that dumps native cell values to the terminal. The editing environment still lacks GNAT/gprbuild and native development libraries; shell syntax checks passed only.

## Native verification and empty-window resize correction (2026-12-25)

User-provided wxWidgets and GTK3 logs for 1326072 completed both assertion modes with all listed conformance, layout, label, entry, checkbox, selector, table cell-readback, table, menu and native deferred queue tests passing. The original wxWidgets table cell-values failure is resolved. The wxWidgets run emitted four non-fatal GTK gtk_window_resize width > 0 diagnostics per assertion mode, reported on stderr. No GTK3 diagnostics were reported. The likely source is nat_wx_show fitting the frame to a content sizer with a zero dimension, particularly for the menu-only native queue scenario. Skip SetSizeHints when the measured content minimum has either non-positive dimension; preserve the frame's requested size in that case, and retain existing behavior for nonempty positive-size layouts. Added an empty-frame Show/Destroy case to the existing native queue test. Verify with G_DEBUG=fatal-criticals ./bin/test_native_queue after a wxWidgets build (or ./tests/run-wx.sh with stderr captured); native compilation is unavailable in the editing environment. The exact warning source and its disappearance still require verification.

## wxWidgets resize verification (2026-12-25)

User log wx_test(1).txt after the empty-sizer correction confirms both assertion modes pass all wxWidgets tests, including the empty-window native queue case, table cell readback, tables and menus. No GTK critical messages, compiler errors or test failures appear in the combined output. The previously reported resize warnings are no longer reproduced. Next implementation milestone: 0.5.7 NAT.Dialogs.


## Agreed API for 0.5.7 NAT.Dialogs (2026-12-25)

The user approved the following first implementation scope. The initial standard-dialog API is now implemented together with the subsequently agreed custom Dialog_Type. Use native synchronous standard dialogs, with no persistent public object for each call.

```ada
with NAT.Windows;

package NAT.Dialogs is

   type Message_Kind_Type is
     (Information, Warning, Error);

   procedure Message
     (Parent : in out Windows.Window_Type'Class;
      Title  : String;
      Text   : String;
      Kind   : Message_Kind_Type := Information);

   function Confirm
     (Parent : in out Windows.Window_Type'Class;
      Title  : String;
      Text   : String) return Boolean;

   function Open_File
     (Parent : in out Windows.Window_Type'Class;
      Title  : String := "Open File") return String;

   function Save_File
     (Parent       : in out Windows.Window_Type'Class;
      Title        : String := "Save File";
      Default_Name : String := "") return String;

   function Select_Directory
     (Parent : in out Windows.Window_Type'Class;
      Title  : String := "Select Directory") return String;

end NAT.Dialogs;
```

Confirm returns True only for affirmative confirmation; No, close and cancellation return False. File/directory selection returns an empty String on cancellation, otherwise the selected path. The file-open dialog selects an existing file; the save dialog confirms overwriting an existing file. Parent must be a live window belonging to the current session. GTK3 uses GtkMessageDialog and GtkFileChooserNative, wxWidgets uses wxMessageDialog, wxFileDialog and wxDirDialog. Destroy/unref native dialog resources when the modal call returns, including on exceptions. Mock must provide deterministic results for tests, with no implicit positive confirmation. Keep dialog operations grouped in nat-backend.ads and preserve existing core validation and lifetime rules. Standard modal dialogs must be callable from an existing NAT event handler, without allowing unrelated or reentrant NAT callbacks in the nested native loop; defer pending outer events safely. Add automated tests and an interactive example when implementing this milestone.

### Original custom modal forms design (superseded by the implementation checkpoint below)

Consider a persistent Dialog_Type derived from Containers.Container_Type, owned by a Window_Type, with ordinary NAT panels, entries, labels, selectors and other controls inside it. A modal Show_Modal returns Accepted or Cancelled; explicit native response buttons or End_Modal can close the modal session without destroying the dialog, allowing the caller to read input values before destruction. Validation can reject an accept action and keep the form open. GTK3 GtkDialog content area and response IDs, wxDialog with sizers and ShowModal/EndModal are the respective native foundations. A custom modal loop requires a scoped NAT modal-dispatch design that serves only the active dialog subtree, defers outer events, handles stale identities and prevents arbitrary nested Application.Run calls. This future design must be agreed and tested separately; the initial five standard operations remain unchanged.


## NAT.Dialogs implementation checkpoint (0.5.7, 2026-12-25)

The user approved the exact combined public package nat-dialogs.ads with Message_Kind_Type (Information, Warning, Error), Dialog_Result_Type (Accepted, Cancelled), the five standard dialog operations above, and Dialog_Type derived from Containers.Container_Type with Create, Add_Button, Show_Modal and End_Modal. No Yes/No/Apply result enumeration values or validation callbacks were added. Native response buttons support multiple additions, and close/Escape/cancel yield Cancelled. The form remains alive and readable after Show_Modal; Destroy releases it. Dialogs are modal-only; inherited Show rejects a Dialog_Type. Parent must be a live window. Use NAT.Panels to configure the dialog's content layout.

GTK3 uses GtkMessageDialog constructed through non-variadic GObject properties (preserves Ada 2012), GtkFileChooserNative, GtkDialog content area and GTK response buttons. wxWidgets uses wxMessageDialog, wxFileDialog, wxDirDialog and wxDialog with separate content/action sizers and native buttons. Standard dialogs use scoped native resources; custom dialogs use the existing lifecycle tree. File dialog cancellation is the empty string, confirmed save prompts before overwriting, selected paths are returned as UTF-8. No public backend-specific flags or types.

The core allows exactly one active modal scope and allows Show_Modal from an ordinary NAT event handler. During a standard modal, unrelated NAT events are deferred; custom modal dispatch is restricted to that dialog's descendants. Outer callbacks are resumed only after the initiating handler returns; nested Application.Run and nested modals are rejected. Destroying the active modal or its owner/ancestor is rejected. GTK removes queued dialog events on modal close and wx captures the modal incarnation for queued dialog events. Native handler exceptions are captured and re-raised on return through the existing exception boundary. The original widget event identities are unchanged.

Added examples/dialogs.adb (all five standard dialogs, plus a native form with existing NAT entries), tests/test_dialogs.adb (lifecycle), tests/nat-test_dialogs.adb (mock results, scoped dispatch, stale events, error recovery) and custom modal response/readback/reopen scenarios in tests/test_native_queue.adb. All three scripts integrate the tests. Native standard-dialog user interaction remains a visual test; automated native tests exercise custom dialogs without manual interaction. The editing environment lacks GNAT/gprbuild and GTK/wx development headers. Shell and C/C++ ABI-header syntax checks passed; all new GTK/GLib/GObject runtime symbols are available. Compilation and all native and mock test runs remain pending on the user's system.

Next action: run all three test scripts, then run ./bin/dialogs on GTK3 and wxWidgets. Verify acceptance and cancellation, entry values, and the five native standard dialogs. Next implementation milestone: NAT.Tabs.

### Dialog compiler correction

User build output for 984977d showed two Ada compilation errors: the new mock child test lacked a separate library subprogram declaration (private descendant visibility), and the core nested-loop guard mixed `or` and `or else` in one expression. Added tests/nat-test_dialogs.ads following the existing mock test structure, and made the guard consistently short-circuiting. The wxWidgets C++ source compiled in the user's run. Full builds/tests remain pending.

### Dialog verification (2026-12-25)

User-provided mock_test.txt, gtk_test(1).txt and wx_test(2).txt for e4a6726 show all automated tests passed in both assertion modes, including the new dialog lifecycle tests, mock modal tests, native deferred/modal queue tests and previous regressions. The user reports the GTK visual example works. The subsequent wxWidgets interactive report is recorded below. GTK3 compiled with two -gnatwm warnings about overwritten initialization counters in New_Message; the cleanup now checks each GValue's nonzero G_Type instead, preserving exception cleanup without the redundant assignments. This warning-only correction requires a GTK rebuild to verify. Next implementation milestone: NAT.Tabs.

### Dialog visual correction (2026-12-25)

The user reports that wxWidgets Confirm displayed Yes/No/Cancel while GTK3 displayed only Yes/No, and that the file selection appeared to show only the directory in the bottom status label. Removed wxCANCEL from the wx confirmation style; No remains the default. wxFileDialog::GetPath already returns the directory and filename, so no change to file retrieval is warranted without evidence that the actual returned path is incomplete. The likely problem is clipping: wxSizer::SetSizeHints fits a frame down to its initial content size. Set the positive minimum client size directly and enlarge only as needed instead of shrinking the frame. Retain the zero-dimensional sizer guard. The dialog example now prints the full Open/Save/Directory results to the terminal, independently of label width, and explicitly displays cancellation. Public APIs, core and GTK dialog adapter are unchanged. Static source checks only; GNAT and wxWidgets development tooling remain unavailable here. Rerun the wx test script and visually verify Yes/No and file-path output after rebuilding. For very long paths, the user may still need to widen the frame or read terminal output. Next milestone: NAT.Tabs.

### Modal architecture simplification (2026-12-25)

The user confirmed the corrected dialog example works, then requested a simpler internal modal architecture before NAT.Tabs. Retain the approved NAT.Dialogs public API and all backend contracts. In nat-core-lifetime.adb replace separate custom/ending/root flags with Modal_Context_Type (Inactive, Standard, Custom, Closing; Root; Dispatching). Closing retains the active dialog identity through native pending-event cleanup, but no longer accepts its callbacks. Ordinary and custom callbacks share one exception-safe dispatch path without clearing the surrounding ordinary callback guard. Cache each node's dialog root once on creation (dialog owns itself; descendants inherit their parent's root; ordinary widgets have no dialog). No reparenting is supported. Remove Dialog_Owner and repeated ancestor walks from event dispatch; Is_Within remains for checking destruction of the active dialog or its ancestors.

The deferred FIFO is required for already queued unrelated events arriving in a nested native loop; it prevents event loss and premature calls into the application. Replace the core doubly linked list with the existing Ada.Containers.Vectors mechanism. Drain by index, copying each event before dispatch, so callbacks may append during the drain without invalidating a cursor or shifting all elements; clear on completion or exception. Native queue implementations are unchanged. Keep all of this in the existing lifetime unit rather than adding a new internal package that would need registry/dispatch access. Nested modals, reentrant callbacks, nested Application.Run and active owner destruction remain rejected. No change to public API or backend ABI.

Extend the existing mock modal test with a second inactive dialog, distinct deferred callbacks to check FIFO ordering, appending to the FIFO during a drained callback, rejection of repeated End_Modal and reentrant closing-modal events. All previous tests remain. Static checks completed; this environment lacks GNAT/gprbuild and native development tools, so run all three test scripts on the user's system before starting NAT.Tabs.

### Dialog widget integration test (2026-12-25)

Added the shared public-API test helper tests/test_dialog_widgets.ads/.adb. Build_Content takes NAT.Containers.Container_Type'Class and builds identical nested panels, grid/vertical layouts, labels, entry, checkbox, selector, table and button in an ordinary window and then a custom dialog. The test checks initial values, edits/reads all controls in a real modal callback, verifies Accepted and Cancelled, reopens without destroying the controls, and verifies direct dialog and owner destruction. Called by nat-test_dialogs (Mock) and test_native_queue (GTK3/wxWidgets), so the existing test scripts run it in both assertion modes. Mock checks zero live handles after the helper. Native test-only queue hook nat_test_queue_button selects the sole NAT button even when a selector and table are present; existing queue hooks keep their behavior. The native backend's actual widget/dispatch implementation, public API and core are unchanged. The Person form in examples/dialogs.adb now includes role, active checkbox, department table and a normal Reset button; accepted data is shown in the status label and terminal. Static source checks only: no GNAT/gprbuild or native development headers in this editing environment. Run all three test scripts and the native dialogs example to verify this integration test together with the preceding modal refactor.

## Styles implementation checkpoint (0.5.9, 2026-12-26)

The approved four inherited Widget_Type operations are Set_Background, Set_Foreground, Set_Font_Size (positive points) and Set_Font_Weight (Normal/Bold). NAT.Styles contains only RGB and weight types, with no body. Keep concrete public widget packages and layout defaults unchanged. Core resolves only live targets on the owner task and rejects menu kinds, which lack a uniform native styling contract. Native styling is best effort within supported widgets: native themes may limit the appearance and font inheritance can differ. GTK uses widget-local CSS providers, one per property, with previous provider removal and destruction cleanup. wx uses native colour and font APIs, preserving current font attributes when modifying size or weight. Mock stores requested values per handle and removes them on destruction; its fault test checks composition and cleanup. The shared style test and interactive example are included in nat.gpr and all test scripts. Static diff, shell and ABI-header checks passed; the installed GTK3 runtime parsed the CSS rules and allocated/freed test providers without a display. No GNAT/gprbuild or native development tools are installed here; full compilation, NAT test runs, and visual verification remain pending. Next action: run all three test scripts on Linux and verify the styles example on both native backends before merging.

## Architecture Review checkpoint (0.6.0, 2026-12-26)

Preserve the public API, core ownership and modal/event invariants, the single
nat-backend.ads contract and the spec-only layout/styles packages. Require_Node
validates session, busy state and liveness once and returns a node by value.
Require_Handle validates an exact widget kind; Text_Handle, Style_Handle and
Selector_Handle retain their specific checks. Check_Text centralizes embedded
NUL rejection for create, text setters, selector items, tables and dialogs.
The wxWidgets adapter now permits ordinary controls directly in windows.
Its named Widget_Kind constants and explicit Native_Kind mapping preserve
existing numeric C ABI codes independently of enum order.

Extend existing conformance, label and entry tests; no new public packages,
backend interface changes or example changes. Version is 0.6.0. GNAT/gprbuild
and native development tooling are unavailable here. Run all three test
scripts in both assertion modes before merging.

### Final design compliance checkpoint (0.6.0, 2026-12-26)

User log nat_tests(1).log confirms the initial architecture review at c88a1fd compiled and passed all three automated test scripts in both assertion modes (92 successful test messages; 6000 stress-conformance widget trees). No compiler warnings, errors or GTK criticals were reported. Physical native interaction tests remain unconfirmed.

After the architecture review, the user explicitly chose to retain the simple Lifetime architecture. The proposed native-handle parent links, retired-subtree cleanup and abandoned-session recovery were reverted. The original shared Finalize/Destroy path and stable Ada-address ownership registry are restored. Backend finalization cleanup must succeed; failure at scope exit is a documented unsupported case, not an automatically recoverable session. Explicit Destroy failure remains retryable. Keep the missing Application.Create and Dialog.Create postconditions, close-as-hide/cancel documentation, and current package list. Unexpected external native destruction invalidation remains open. No new public operations or backend ABI changes.

The original mock fault tests for explicit destruction failure/retry and existing regressions are retained. Shared conformance covers tab creation and selection, invalid index, scope exit and recursive cleanup. User log nat_tests(2).log confirms all three scripts passed in both assertion modes after e95ed25, including Tab lifetime tests passed in all six configurations. No compiler warnings, errors or GTK criticals were reported. Physical native event tests remain outstanding.

## Local IMO snapshot — redraw batching

The bundled snapshot supports `Window.Begin_Update` / `Window.End_Update`
as a synchronous visual batching hint. Only the wxWidgets implementation
suppresses redraws (`wxWindowUpdateLocker`); GTK and mock retain their
defaults. Preserve balanced and nested batches, live-window validation,
and release all lockers before destroying the native window. Do not wrap
arbitrary event callbacks or modal loops in implicit redraw locks. The Ada
style test and native wx presentation regression cover the new calls,
nested updates, page replacement and destruction with a pending lock.
GNAT/GPRbuild and native development headers are unavailable in the editing
environment; actual compile and visual checks remain pending.

## Local Win32 preview

The additional build selection is intentionally isolated: Windows x64,
direct Unicode Win32 C imports from Ada, native basic widgets, box layout
and deferred events using core-issued identities. No new public API or
core lifecycle changes. Unsupported abstract operations raise GUI_Error;
do not silently simulate them. The preview is not a full conformance
backend yet. Build with build-win32.bat and run bin/win32/win32_preview.exe.
The developer confirmed the initial basic window working. The next local
milestone adds native checkbox, selector, report-mode ListView and HMENU
menu support. No change to public types, core dispatch or other adapters.
Keep 1-based selection, native cell ownership, silent programmatic changes
and deferred user events. Native menu bars remain at the system position.
The shared checkbox, selector, table, cell and menu tests are built by
build-win32.bat and run in both assertion modes by tests/run-win32.bat.
The new controls and event paths await native Windows verification.

The IMO GUI trial adds content-based non-expanding panel sizing, uniform
grid layout, minimum sizes, native fonts, GDI background brushes and label,
entry and table foreground colours; release owned GDI resources on native
destruction. Button/selector/checkbox colours follow the Windows theme.
Native message and confirmation dialogs use MessageBoxW (No is default).
File/custom dialogs and tabs remain unsupported; CSS and redraw batching
retain no-op defaults. Keep public/core and GTK/wx/mock unchanged. The
new src/frontend/gui/build_win32.bat target keeps IMO's diagnostic console
and produces bin/imo_gui_win32.exe. Compilation and visual verification
of this milestone remain pending on Windows.

### Win32 presentation polish

The developer confirmed the initial IMO GUI running on Windows (screenshot
also shows field-level validation). Preserve native BUTTON input and event
semantics; use the standard BS_OWNERDRAW paint hook only for explicitly
coloured buttons, with native pressed/focus indicators. No new public
widget API or GUI application code. Unstyled panels borrow the nearest
ancestor brush only while painting; they do not own it. Text controls
use owned 10 pt Segoe UI fonts by default, including the list-view header.
The Win32 script now runs the existing style test in both assertion modes.
The follow-up visual polish and automated tests await Windows verification.

### Win32 redraw batching

The developer confirmed the presentation polish and reported navigation
flicker. IMO already pairs Window.Begin_Update / End_Update including on
exceptions; keep the application and public/core API unchanged. Win32 now
tracks a per-frame nesting depth, sends WM_SETREDRAW only on the outer
batch of a shown frame, defers layout during Show/WM_SIZE, moves controls
with repaint disabled, and schedules client/child redrawing at thaw rather
than invalidating the native menu or title bar. Close and destroy cancel
an outstanding suspension; exceptional exit from update/layout thaws the
frame before re-raising. The new Windows-only test exercises hidden and
unrelated frames, nested batches, page replacement, final native geometry,
close during update and destruction with pending update. The test scripts
include it in both assertion modes. Native compilation and flicker testing
remain pending in the Windows environment.

### Win32 selector presentation

At ef1d92e the developer reported seven passing Win32 tests in both assertion
modes. Keep the native COMBOBOX and shared selector API; empty Win32 selectors
are disabled until populated, and the popup height follows the native font
and number of items up to ten rows. A Windows-only test covers enable/disable,
geometry before and after layout/font changes, and preserving selection. Run
it through tests/run-win32.bat in both assertion modes. Native verification
of the new regression remains pending.
