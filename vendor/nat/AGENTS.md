# NAT — Agent and contributor guide

## Project and current status

NAT (Native Ada Application Toolkit), repository adxflow/nat, local checkout nat-minimal, is an experimental clean-room Ada-native GUI toolkit. Current development: Object Core refactor (public API and backend contract unchanged). Previous verified milestone: 0.6.0 Architecture Review (2026-12-26). The 0.5.9 Styles implementation was merged after the user reported all three automated test suites passing in both assertion modes, and working GTK3 and wxWidgets visual examples. User log nat_tests(1).log verifies all three test scripts in both assertion modes at c88a1fd (92 successful test messages, no reported warnings or errors). User log nat_tests(2).log after e95ed25 confirms all six backend/assertion-mode runs, including the retained Create postconditions and new tab lifetime coverage (98 successful test messages, 6000 conformance widget trees, no reported warnings, errors or GTK criticals). Physical native event tests remain unconfirmed. Earlier checkpoint notes below are historical.

## Design principles

- Ada 2012, idiomatic tagged types, limited controlled objects, simple object-oriented public API.
- Keep public widget API, core lifecycle/event management and backend adapters separate.
- Keep the entire backend contract in the single `nat-backend.ads` spec (no body, no extra shared implementation package). Concrete backends must not import Core, public widget packages or another concrete backend. Register event callbacks through the contract; translate public values and delegate typed operations in the respective public package body.
- Name every backend primitive using its declaring interface's prefix (`Object_Operation`); factories keep the created object's prefix and the five standard dialog operations on Driver use the Dialog_ prefix. Inherited primitives keep their original prefix. Public API names remain unprefixed.
- Keep the mock backend as the default; GTK3 and wxWidgets are verified native alternatives; Win32 is a Windows x64 native backend verified by the user for integration into main; Mock remains the default.
- Give each concrete backend its own named package (`NAT.Backend.Mock`, `NAT.Backend.GTK`, `NAT.Backend.WxWidgets`, `NAT.Backend.Win32`). `NAT_BACKEND` selects one source directory at build time; `NAT.Backend.Selected` is only a spec-level package renaming. Do not introduce runtime backend selection.
- Use native controls and native layout rather than custom drawing. Exact native metrics may differ.
- Avoid speculative abstractions, unnecessary refactoring and unrelated changes.
- Prefer overridable event methods over application-side callback pointer plumbing.
- Programmatic initialization and setters must not emit user change events.
- Keep public behavior consistent across backends; use native Win32 controls/dialogs rather than silently simulating missing features.
- Extend existing contracts and tests when adding widgets; do not bypass the core.

## Lifecycle and event invariants

Public widgets and the application are limited controlled objects. Core.Objects owns a typed binding per wrapper; the binding owns its allocated class-wide backend object and links to the parent and children. No raw Ada address registry, global widget vector or widget-kind enumeration. Preserve the three lifecycle states Unbound, Alive and Destroying. NAT.Containers remains the type-safe parent abstraction. Core.Events maintains the non-reused IDs, borrowed typed targets, dispatch and modal state; Core.Session owns the task check. Never retain active container references across callbacks.

All object operations and finalization occur on the session owner task; native GUI work requires the main OS thread. Reject reentrant lifecycle mutation. Backend Create rolls back on failure. Failed Destroy retains a live backend object for retry; parent destruction may already have removed children. Automatic Finalize uses the same Destroy path; backend cleanup during finalization must succeed. Failure at scope exit can leave invalid borrowed references and continued GUI use is unsupported. Do not add a separate retired-resource/session-recovery mechanism.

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

## Backend package separation (2026-12-29)

On `feature/backend-interface`, the concrete GTK3, wxWidgets and Mock
implementations now live in their own named packages. Each backend directory
contains a spec-only `NAT.Backend.Selected` package renaming, selected by
`nat.gpr`. No runtime selector or factory was added; the existing driver
accessor, abstract operations, public widgets, core and native event logic
are unchanged. The mock fault injection self-reference now uses the concrete
package name. All three existing backend source directories and build
commands remain unchanged.

Local Linux GNAT 14.2.0/GPRbuild verification: `./tests/run.sh` passed in
both assertion modes (including 2,000 conformance widget trees total). All
GTK programs compiled and linked in both modes against the installed GTK3
runtime libraries using local linker flags. The wxWidgets Ada adapter and
core lifetime body compiled in both modes. No warnings or test failures
were reported in these checks. Native runtime tests and the full wxWidgets
C++ build remain pending: no graphical display or wx development headers
are available here. Re-run `./tests/run-gtk.sh` and `./tests/run-wx.sh` on a
system with the native development packages and a display before merging.

## Independent backend contract (2026-12-29)

All common backend value types, handles, GUI_Error identity, event callbacks
and 35 abstract operations now reside in the single `nat-backend.ads` spec.
The contract has only an Ada standard-library context dependency; concrete
backends have no Core, public-widget or sibling-backend dependency. Core
registers the library-lifetime event handler and active-modal-event query
before application creation and translates public layout, style, table and
dialog types without changing any public widget package. The mock's reentry
fault injection receives the same Core.Destroy operation from the fault test
as a test-only callback, preserving the original lifecycle checks. Backend
selection remains a compile-time package renaming. Native bindings, C++ ABI
and lifecycle/event semantics are intended to remain unchanged.

Static source/dependency and override-coverage checks passed. At the user's
request, no compilation or runtime test was performed for this change. Run
all three existing test scripts in both assertion modes when requested.

## Typed creation and standard-dialog contract (2026-12-29)

The single backend spec now declares 52 abstract operations, including 15
specific Create_* operations instead of a generic abstract Create. Only
applicable parameters are passed, including positive window/dialog sizes,
typed event identities and Boolean Checked. Object_Handle excludes zero
for successful creation and object operations; the core uses it for live
registry nodes and retains Handle_Type/No_Handle for transitional values.
Kind_Type is retained only for Core/adapter classification, and each concrete
backend independently reuses its own private creation/rollback helper.
The wxWidgets C++ ABI is unchanged; initial checkbox state is converted to
its pre-existing native encoding only inside the wx adapter.

Row_Index, Column_Index and Item_Index document 1-based positional indices;
Row_Selection and Item_Selection allow zero for no selection. Message, Confirm,
Open_File, Save_File and Select_Directory replace the generic standard-dialog
operations. The native adapters can still use their private mode helpers.
Core retains the existing exception-safe modal scope and the public widget
specifications are unchanged. Extended existing mock dialog and fault tests
for one-shot message consumption, selected/cancelled file and directory
results and nonzero handles.

Static operation-profile and dependency checks passed for all three adapters;
no compilation or runtime test execution was performed per the user's request.

## Internal widget classification

`Kind_Type` is removed from `nat-backend.ads` because none of the 52 abstract
operations requires it. Each concrete adapter owns its local widget-kind
enum; Core owns the separate enum used by its lifetime registry. Public
widget bodies refer only to Core.Lifetime for creation classifications and
no longer import NAT.Backend. No new shared package or generic factory was
introduced. Native mappings, callback behavior and public specifications are
unchanged. Static dependency and contract checks passed; no compilation or
runtime tests were performed per the user's request.

## Backend contract readability review

The single spec groups creation and operations by capability and uses consistent
declaration formatting. Preserve the existing Table_, Menu_ and Dialog_
prefixes; Table_Clear_Rows, Table_Set_Selected_Row, Table_Get_Selected_Row and
Dialog_Add_Response_Button describe their exact effects. Standard backend
dialogs use Show_Message, Confirm, Select_File, Select_Save_Path and
Select_Directory; reusable custom modals use Create_Dialog,
Dialog_Add_Response_Button, Run_Modal and End_Modal. Public widget API names
remain unchanged. Set_Layout requires positive Columns and the event query
parameter is named Belongs_To_Active_Dialog. Add operation-specific GUI_Error
diagnostic messages rather than a shared logging subsystem. Keep all 52
abstract operations and existing callback/lifetime behavior; do not introduce
additional shared packages or speculative widget operations.

Static operation-profile and dependency checks passed for all three adapters.
No compilation or runtime test execution was performed per the user's request.

## Explicit Object_Operation backend names

All 56 abstract operations use the Object_Operation naming convention, including
creation, application lifecycle and dialogs. Label and Entry text operations and
Selector and Tab_Bar selection operations are independent contract primitives;
tab setters take positive Tab_Index and tab getters return Tab_Selection (zero
means no selection). Shared capabilities use Object_Destroy, Widget_Show,
Widget_Set_* styles, Container_Set_Layout (panel/tab) and Driver_Set_Event_Callbacks.
Concrete adapters may reuse their own private implementation helpers without
adding shared backend packages. The public application API, compile-time backend
selection and native ABI are unchanged.

Static operation-profile and dependency checks passed for all three adapters.
No compilation or runtime test execution was performed per the user's request.


## Object backend contract development branch (2026-12-29)

On `feature/object-backend`, replace the former handle-based Driver
contract with the agreed Ada-native hierarchy of 19 limited interfaces
(including Driver). The contract remains a single file with no body,
`Backend_Error : exception;`, typed limited class-wide factories and
object-specific dispatch. No contract-wide handles, kind enums or
platform pointers. Core owns each class-wide allocation and frees it
after successful native Destroy; public wrapper identities and existing
lifetime/event/modal invariants remain. Only Backend_Error is translated
to public GUI_Error; preserve application callback exceptions.

The adapters for GTK3, wxWidgets and Mock reuse their own native helpers
and local native identities; they may be simplified independently later.
All four container types support layout, including window content separate
from menu bars and custom dialog content separate from response buttons.
New contract capabilities include minimum sizes, panel expansion, label/
button alignment and optional window redraw batching. Public specifications
are unchanged. Win32 remains a future standalone adapter (the older IMO
vendor implementation was consulted during design, not imported).
The direct object-contract test is integrated into all three test scripts
in both assertion modes, alongside the existing public API tests.

No compilation or test execution per explicit user instruction. Static
source/interface checks only. Run the tests on request before merging.
Native alignment, new layouts, class-wide allocation/deallocation and
native modal/lifetime behavior require verification.


## Object backend naming convention (2026-12-29)

All 62 contract operations (60 abstract, two optional null operations) use
Object_Operation names. This includes Driver_Set_Event_Callbacks, inherited
Object_/Widget_/Container_ operations, Window_ standard dialogs and updates,
and Dialog_ custom modal operations. The 15 typed factories retain their
existing names. Only primitive identifiers and their references are renamed
in the contract, three backend adapters, Core and the direct backend test.
The public API, native bindings, operation profiles and behavior are unchanged
by design. No compilation or tests were run at the user's request.


## Standard dialog ownership (2026-12-29)

The five synchronous standard dialogs are Driver operations with an explicit
live Window_Type'Class parent and the Dialog_ prefix: Dialog_Show_Message,
Dialog_Confirm, Dialog_Select_File, Dialog_Select_Save_Path and
Dialog_Select_Directory. Window is not responsible for creating dialogs.
Reusable Dialog_Type operations remain unchanged. Core preserves its modal
scope and error translation; the GTK3, wxWidgets and Mock adapters preserve
their native behavior and local helpers. No compilation or tests were run.


## Application_Stop (2026-12-29)

The contract now has 63 operations (61 abstract, two optional null). The
public NAT.Application.Stop dispatches to Application_Stop on the live
backend object. The owner-task and lifetime checks remain enforced.
Stop is idempotent, exits after the current callback, preserves ordinary
windows and widgets, discards queued callbacks of the stopped run, and
allows Run again. A modal nested in Run is cancelled without destruction;
a standalone modal is not an application Run. New modal calls during
stopping are rejected. GTK quits its outer loop after modal unwinding,
wxWidgets invalidates posted NAT events by epoch, and Mock simulates stop.
The existing backend contract, mock event/modal and native queue tests
cover idle stop, callback stop, lifecycle and restart. Compilation and
test execution remain pending by user request.


## Win32 preview import (2026-12-29)

Imported the Unicode Windows x64 adapter from adxflow/imo, vendor source blob
f384f9f9ecc79509f0d279aceaf6c9ba71a63e47. Ported its native helpers to the
63-operation limited-object contract, with callback registration, typed
factories, Stop and backend-local native handles. No public API or shared
contract changes. Select win32 at compile time in nat.gpr. Existing
GTK3, wxWidgets and Mock implementations remain unchanged.

This is a preview, not a fully conforming fourth backend: custom Dialog,
Tab_Bar/Tab and file/directory selectors remain unsupported as in the
vendor source, and raise Backend_Error. Preview smoke/regression tests are
separate from the existing full suites. Native layout/style/event parity
and Windows x64 ABI behavior need verification. No compilation or tests
were performed per user instruction. Keep this on feature/win32-backend
until Windows verification and completion of the missing functionality.


## Windows build scripts (2026-12-29)

Use the IMO-derived build-win32.bat and tests/run-win32.bat on Windows x64;
toolchain discovery retains the vendor MSYS2 UCRT64 and NAT_TOOLCHAIN
options. Isolate Win32 build outputs in obj/win32 and bin/win32. The vendor
Win32 preview and
selector regression are retained, and the vendor update-batching regression
now exercises typed backend objects directly (no new public API).
No compilation or test execution performed.


## Win32 contract completion (2026-12-29)

The user reported the initial Windows build and preview working. Implemented
native file open/save/folder selection with IFileDialog (COM STA, ole32,
Unicode paths, cancellation and ownership cleanup), reusable custom dialogs
with native response buttons and modal-aware deferred dispatch, and
SysTabControl32 tabs with independent child page layouts. Modal scopes
restore enabled states and discard events belonging to the closed modal;
Stop cancels a nested modal without destroying widgets. The shared
63-operation contract, Core, public API and other adapters remain unchanged.

The Windows batch runner includes the shared contract,
conformance, dialog lifecycle, native queue/widget integration and
Win32-specific tab/modal regression tests in both assertion modes.
Interactive dialogs.exe and tabs.exe are built on Win32 as well. The
interactive file/directory dialogs are not opened by automated tests.
No compilation or test execution was performed by the assistant per user
instruction. The subsequent user verification is recorded below.


## Win32 verification and integration (2026-12-29)

The user's Windows log at 91b4870 confirms PASS for test_native_queue
(deferred queue and dialog widget integration), test_win32_tabs and
test_win32_dialogs. The user also ran test_native_events: REMOVE_SELF,
REMOVE_PARENT and FAIL passed. tabs.exe and dialogs.exe ran successfully;
file open, save path, folder selection and custom person form returned
results. The provided test log is a tail; it does not enumerate every
test or both assertion modes. Do not invent additional verification.

The user approved merging feature/win32-backend into main. Main now has
four independent compile-time-selectable backend implementations using
the unchanged 19-interface, 63-operation contract. No public API, Core,
backend contract or other adapter changes were needed for Win32. No
additional build or test execution was performed during integration.


## Windows scripts cleanup (2026-12-29)

Removed the redundant Win32 shell wrappers. Use build-win32.bat and
tests/run-win32.bat on Windows; cross-compilation remains possible by
invoking GPRbuild directly with the appropriate target toolchain.
No compilation or tests were run.

## Portable layout/presentation extension (2026-12-29)

The user approved extending NAT on main before migrating IMO's vendored fork.
The public API exposes the existing contract's Panel.Create Expand option,
Widget.Set_Minimum_Size, Label/Button.Set_Text_Alignment (NAT.Styles.Left,
Center, Right), and Window.Begin_Update/End_Update. Existing defaults and the
single nat-backend.ads contract remain unchanged. Core performs validation
and dispatch; Mock and Win32 already implement the required contract. GTK
panels have an event-box wrapper for explicit backgrounds; wxWidgets updates
text geometry, minimum-size layout, growable grid columns and scoped native
redraw batching. wxGTK3 alignment uses native GTK3 controls; wx builds now
source wx-env.sh (GTK3 development flags needed only for wxGTK3). No raw CSS,
alternate menu position or IMO changes. Added public API regression scenarios,
a native wx label-layout regression and updated styles example. Static review
and shell syntax checks only; per user instruction, do not compile or run
tests unless explicitly asked. All new build and runtime verification remains
pending.

## Minimum-size implementation review

The follow-up review identified Win32 minimum sizes being stored without
native tracking or live relayout, and a wxWidgets shutdown ordering risk.
The Win32 adapter now propagates explicit constraints through nested
containers and box/grid layouts, enforces top-level tracking limits,
grows normal frames when needed and updates visible layouts immediately
or at the end of a redraw batch. Zero restores the native default without
forcing a shrink; maximized/minimized frames are not forcibly resized.
The native combo-box closed field retains native height behavior. wxWidgets
releases redraw lockers before wxEntryCleanup. Added Win32 native geometry
regression coverage. No new public methods, backend contract changes, IMO
changes, builds or test runs.

### Object Core refactor (current)

Replaces the historical Core.Lifetime unit with Core.Objects and Core.Events; Core.Session is retained. The public package bodies dispatch widget-specific operations directly through typed backend interfaces. Visible public declarations, the backend contract, and all concrete backends stay unchanged. No compilation or tests were requested; perform only static review until the user explicitly requests a build or test run.

## Experimental NAT.Net and NAT.Web integration (2026-12-31)

On IMO's `experiment/nat-web` branch, NAT.Net owns TCP connections and
listeners through its standalone limited-controlled public API and native
backend contract. NAT.Web uses only this API for transport. Its Server
owns the accept loop and dispatches callbacks; private Protocol parses
and frames HTTP; the namespace has no body. Keep GUI, network transport
and application protocol dependencies one-way. No change to desktop
adapters or upstream NAT is part of this experiment.

The user reported successful standalone Net and Web stress tests before
integration. Python/shell syntax and dependency checks pass; a fresh Ada
build and runtime verification are pending (GNAT/GPRbuild unavailable).
Use `tests/run-net.sh` (separate executables per assertion mode),
`tests/run-http.sh` and IMO's `tests/run-web.sh`.
