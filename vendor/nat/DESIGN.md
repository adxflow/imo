# NAT — Native Ada Application Toolkit

> Simple by design. Safe by construction. Built to last.

## 1. Design philosophy

**Use Ada's language features instead of inventing framework mechanisms.**

NAT is a native, type-safe, backend-independent GUI toolkit. Its purpose is to provide a small, understandable and durable foundation for Ada desktop applications.

Prefer language guarantees to framework conventions, compile-time checks to runtime checks, explicit ownership to implicit ownership, and composition to unnecessary inheritance. Use abstractions only where they solve a concrete problem. Correctness takes precedence over convenience.

## 2. Architecture

NAT consists of three layers:

| Layer | Goal | Responsibility |
| --- | --- | --- |
| Public | Simplicity | Stable application API and typed widgets |
| Core | Reliability | Lifetime, ownership, events and session management |
| Backend | Portability | Typed backend contract and native platform integration |

```text
src/
├── public/
│   ├── NAT
│   ├── NAT.Application
│   ├── NAT.Widgets
│   ├── NAT.Containers
│   ├── NAT.Windows
│   ├── NAT.Panels
│   ├── NAT.Buttons
│   ├── NAT.Labels
│   ├── NAT.Entries
│   ├── NAT.Checkboxes
│   ├── NAT.Selectors
│   ├── NAT.Tables
│   ├── NAT.Menus
│   ├── NAT.Tabs
│   ├── NAT.Dialogs
│   ├── NAT.Layout
│   └── NAT.Styles
├── core/
│   ├── NAT.Core
│   ├── NAT.Core.Objects
│   ├── NAT.Core.Events
│   └── NAT.Core.Session
└── backend/
    ├── NAT.Backend
    ├── gtk/
    │   ├── NAT.Backend.GTK
    │   └── NAT.Backend.Selected (renames GTK)
    ├── wxwidgets/
    │   ├── NAT.Backend.WxWidgets
    │   └── NAT.Backend.Selected (renames WxWidgets)
    └── mock/
        ├── NAT.Backend.Mock
        └── NAT.Backend.Selected (renames Mock)
```

This is the logical structure of NAT 0.6.0. Other widgets (including toolbars) and additional native backends are future work; Qt5, Qt6, FLTK and GWindows remain candidates, not verified implementations. Grid is currently a layout mode, not a separate public widget package. Core.Objects manages typed bindings and the ownership tree; Core.Events manages event identities, dispatch and modal scope; Core.Session manages the owner task.

Public bodies depend on internal Core services. Core uses the abstract backend contract. Public package bodies use the build-selected driver accessor and typed backend interfaces, never a concrete backend implementation by name. Each concrete backend has its own package specification and body. `nat.gpr` includes exactly one backend directory, whose spec-only `NAT.Backend.Selected` is an Ada package renaming of that implementation. The existing driver accessor returns that backend’s instance; it is not a runtime backend selector. Concrete backends depend on the single `nat-backend.ads` contract, their own packages and standard/native libraries; they must never depend on Core, public widget packages or another concrete backend. That contract defines all backend-neutral values and the event callbacks. NAT.Application registers Core.Events callbacks before application creation; public package bodies translate public values and backend failures at the boundary. The public widget API remains unchanged. Avoid circular dependencies and exposure of native handles to application code.

## 3. Public — Simplicity

Use distinct tagged, limited private widget types. Expose meaningful operations, not internal mechanisms. Prefer static type safety over universal widget IDs and runtime kind checks. Use virtual `On_*` operations for events and explicit parent-child relationships for composition.

The reference application is:

```ada
with NAT.Application;
with NAT.Windows;
with NAT.Panels;
with NAT.Labels;
with NAT.Buttons;
with NAT.Layout;

procedure Main is

   Application : NAT.Application.Application_Type;
   Window      : NAT.Windows.Window_Type;
   Panel       : NAT.Panels.Panel_Type;
   Label       : NAT.Labels.Label_Type;
   Button      : NAT.Buttons.Button_Type;

begin
   Application.Create;
   Window.Create (Application, "NAT", 800, 600);
   Panel.Create (Window);

   Panel.Set_Layout
     (NAT.Layout.Vertical,
      Padding => 16,
      Spacing => 8);

   Label.Create (Panel, "Hello Ada");
   Button.Create (Panel, "Save");

   Window.Show;
   Application.Run;
end Main;
```

No explicit driver, native handle, allocation or mandatory manual cleanup is required in normal application code. The same source should compile against each conforming backend.

Use consistent names: `Create`, `Run`, `Stop`, `Destroy`, `Set_*`, `Get_*`, `Is_*`, `Has_*`, `Add_*`, `Remove_*`, `Clear`, `Show`, `Hide`, `Enable`, `Disable`, and `On_*`. Define distinct types for semantically different identifiers and indices. Use UTF-8 for public text strings; embedded NUL is rejected by the backend. Callers must supply valid UTF-8. Specify layout units, sizing, expansion and event semantics independently of backend behavior.

## 4. Core — Reliability

### Lifetime and ownership

Use `Ada.Finalization.Limited_Controlled` where objects own resources. Prevent accidental copying. Model widget lifetime with exactly three stable states:

```ada
type State_Type is (Unbound, Alive, Destroying);
```

```text
Unbound -- successful Create --> Alive
Alive   -- Destroy -----------> Destroying
Destroying -- cleanup --------> Unbound
```

Creation is transactional: a failed creation rolls back resources and leaves the object unbound. Prevent reentrant creation while initialization is in progress without exposing a partially initialized object. Destruction is idempotent and reentrant-safe. A destroyed object may be recreated.

The parent-child tree coordinates native resource lifetime; it does not imply ownership of the Ada object's storage. Parent destruction invalidates descendants, and finalization detaches objects safely regardless of valid scope-exit order. Closing a native window using the title bar hides it; the wrapper and its children remain alive and may be shown again. The event loop returns when no windows remain visible or Application.Stop requests exit. Stop preserves the ordinary window tree and visibility, discards pending callbacks of the stopped run, and permits another Run. Stop is idempotent and does nothing outside Run on a live application. A nested active modal is cancelled before the outer loop returns; no objects are destroyed. Explicit Destroy and automatic Finalize invalidate wrappers and release resources. Modal dialog close cancels the modal session without destroying the dialog. Unexpected external native destruction must eventually invalidate wrappers as well; notification-based invalidation is not implemented yet, so native resources must be destroyed through NAT. Release each native resource exactly once. Never dispatch to a destroyed object or a previous incarnation of a recreated object. Account explicitly for delayed native destruction and callbacks.

Each controlled wrapper owns an opaque private binding. Core.Objects allocates this binding lazily, stores an owned class-wide backend object and links the binding to its parent and siblings. Destroy releases the native object and detaches the binding; Finalize also frees the binding itself. Inactive wrappers retain no parent or child links and can be created again. Core.Events maps each non-reused event identity to a borrowed typed wrapper reference and handler, never a raw Ada address. It copies registrations before callbacks and removes them when the binding is destroyed. Explicit Destroy failure preserves the retryable live backend object and any surviving wrappers; a failed parent destruction may already have removed some descendants. Successful backend cleanup during finalization is required; continued GUI use after a failure at scope exit is unsupported. Finalization must occur on the session owner task.

### Events and concurrency

Use discriminated records for typed internal event data where appropriate. Preserve virtual event operations in the public API. Validate event target identity and lifetime before dispatch. Define the behavior of programmatic changes, nested events, destruction during callbacks and callback exceptions.

Respect native GUI thread requirements. Establish one GUI owner task per application session, on the required platform thread. Do not introduce a separate GUI task merely because Ada supports tasking. Use protected objects only for genuine cross-task synchronization; do not hold protected locks while invoking application callbacks. Define a safe cross-task handoff before supporting background GUI updates.

### Contracts and invariants

Use `Pre`, `Post`, predicates, quantified expressions and `Type_Invariant` where they clarify and enforce meaningful contracts. Keep invariants valid at their defined checking boundaries, including exception paths. Essential lifetime, thread and resource checks must remain effective when assertions are disabled. Contracts supplement, rather than replace, safe implementation.

## 5. Backend — Portability

Define the single toolkit-independent contract in `nat-backend.ads`, with no body and no dependency on other NAT GUI packages. Use Ada limited interfaces to express the object hierarchy: Object is the lifetime root; Application and the three menu types descend directly from it; Widget adds visibility, minimum size and style; Container adds layout; Window, Panel, Tab and Dialog are containers. Button, Label, Entry, Checkbox, Selector, Table and Tab_Bar are widgets. The independent Driver registers callbacks, opens temporary standard dialogs, and constructs typed limited class-wide objects with type-safe parents. No generic Create, contract-wide handle, classification enum or native pointer is exposed. Every backend operation uses its declaring interface's prefix (`Object_Operation`), including optional window operations and `Driver_Set_Event_Callbacks`. Factories retain the created object's prefix (`Window_Create`, `Label_Create`, etc.); the five standard dialog operations on Driver retain the `Dialog_` prefix. Inherited operations keep their original interface's prefix; the public API retains its shorter, unprefixed names.

Core owns the allocated backend Ada objects and releases their storage only after successful native destruction. Backends own their native resources and may use implementation-local handles or native objects. A failed native Object_Destroy before release leaves the backend object alive and retryable; Object_Destroy is idempotent on a released object. Factories are transactional. Keep existing public controlled wrappers and Core event/lifetime checks. Use 1-based row, column, item and tab indices and zero-inclusive selection subtypes. Container layout is configured before content children; native menus and modal response rows remain separate. Driver standard dialogs are synchronous and take a live Window as their explicit modal parent; they do not create persistent backend Ada objects. Reusable Dialog objects implement Dialog_Run_Modal/Dialog_End_Modal. Optional Window_Begin_Update/Window_End_Update do not alter visibility. Minimum sizes and dimensions are logical pixels and font sizes are points. Text alignment belongs to Label and Button.

Use the independent `Backend_Error` for native failures, with operation-specific diagnostics. Core translates this exception to the public `NAT.GUI_Error`; application callback exceptions are preserved. User cancellation is a normal result. Do not silently ignore mandatory operations. Use native controls and layouts rather than a custom renderer. A backend is not conforming until its required tests pass.

Keep C/C++ interoperability boundaries narrow. Define ownership, encoding, error translation and callback lifetime at each boundary. No Ada or C++ exception may propagate across an incompatible foreign ABI boundary. Share backend implementation code only where it reduces duplication without obscuring platform behavior.

### Native table ownership

`NAT.Tables` is an ordinary widget, not an MVC or database abstraction. It exposes columns, positional rows and a single selection. The single common backend specification (`nat-backend.ads`) contains the primitive table operations alongside the other controls. GTK owns cell values in GtkListStore, wxWidgets in wxListCtrl, and mock in backend-local test data. No shared row-ID or cell model is kept by NAT.

## 6. Language and dependency policy

Target Ada 2012 as the baseline. Prefer standard Ada packages and language constructs. Use private packages to hide implementation details, limited types for identity and ownership, and strong typing for domain distinctions. Use generics, inheritance, tasking and protected objects only where justified. Isolate compiler-specific features and foreign bindings. Avoid unnecessary runtime dependencies, global managers, factories and generic property systems.

## 7. Verification

Reliability is a design goal, not an unverified guarantee. Maintain shared tests across all backends:

- Core tests: lifecycle transitions, rollback, finalization, parent-child invalidation and repeated destruction.
- Event tests: stale events, recreation, reentrancy, callback exceptions and owner-task enforcement.
- Backend conformance: windows, layouts, widgets, tables, selectors, styling and event semantics.
- Mock fault injection: failures at resource acquisition and cleanup boundaries.
- Stress tests: repeated create/destroy, multiple windows and shutdown during event delivery.
- Native diagnostics: sanitizers or memory-checking tools where supported.
- Build and run tests with assertions enabled and disabled.

Keep the reference application and shared examples backend-independent. Record tested platforms and limitations; do not infer support from compilation alone. Include explicit destruction failure/retry tests and shared tab lifecycle tests. Native queue-injection tests do not replace physical user-interaction tests.

## 8. Evolution and stability

Before 1.0, refine the API deliberately. After 1.0, preserve documented source compatibility wherever possible and document incompatible changes explicitly. Internal implementation may evolve without exposing new complexity to application developers. Keep the public specification authoritative and maintain API snapshots and conformance tests.

This document defines the agreed design direction. It does not certify the current implementation or replace a source audit. Exact package boundaries, accessibility rules, ownership mechanics and native lifecycle behavior require implementation and verification.

## 9. Design review question

**Can Ada already guarantee this property, or do we actually need to implement it ourselves?**

If a simpler language-level solution exists, prefer it.


### Win32

Win32 is a compile-time-selectable Windows x64 adapter of the same
backend contract, imported from the older IMO vendor implementation.
Native HWND/HMENU identities and Unicode API bindings are private to it.
The existing backend contract and Core are not specialized for Win32.

- File open/save and directory selection use the common IFileDialog COM
  interface. Each call balances its COM initialization, releases shell
  interfaces and frees the returned path. A cancelled call returns an
  empty string; UTF-16 paths are converted to UTF-8 without a MAX_PATH
  buffer. Save confirms overwrites without writing the file.
- The native tab control owns the page order and selection; each page
  has a child HWND and independent content layout. Only the selected
  page is visible. Removal preserves/adjusts the native selection
  without emitting a user event.
- A custom modal is an owned top-level HWND with independent response
  buttons. Its nested pump can run standalone or inside Application_Run,
  keeps Ada callbacks outside the foreign ABI, disables other ordinary
  windows for the scope, and restores them on every exit. Modal close,
  Stop and callback errors preserve the reusable widget tree and purge
  captured identities belonging to the closing dialog.

Windows verification (2026-12-29, 91b4870): the user reported passing
native queue, dialog widget, tab and modal tests, all three interactive
native event scenarios, and successful tabs and dialogs examples, including
file open/save, folder selection and the custom form. Win32 is integrated
into main with the same contract and compile-time selection as the other
three adapters. No additional build or tests were run during integration.

### Public layout and presentation

Expose the existing backend capabilities through the typed public objects:
`Panel.Create (Expand => False)`, `Widget.Set_Minimum_Size`,
`Label.Set_Text_Alignment`, `Button.Set_Text_Alignment` and the optional
`Window.Begin_Update` / `End_Update`. Core validates the live object and
translates public values; it does not store a separate layout or style model.
Zero minimum dimensions request native defaults. Expansion is along a parent
box layout's main axis. Text alignment is separate from layout alignment.
Redraw batching is nested, only an optimization, and must not affect
visibility or event semantics. Pair calls even on exceptions.
The single backend contract remains unchanged; do not expose native CSS
or application-specific menu placement through it.
