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
│   ├── NAT.Core.Lifetime
│   └── NAT.Core.Session
└── backend/
    ├── NAT.Backend
    ├── NAT.Backend.Selected (build-time selection)
    ├── GTK
    ├── wxWidgets
    └── Mock
```

This is the logical structure of NAT 0.6.0. Other widgets (including toolbars) and additional native backends are future work; Qt5, Qt6, FLTK and GWindows remain candidates, not verified implementations. Grid is currently a layout mode, not a separate public widget package. Event dispatch lives in NAT.Core.Lifetime together with the ownership registry. Do not split packages or add abstractions solely to match a speculative target tree.

Public bodies depend on internal Core services. Core uses the abstract backend contract and the build-selected driver accessor, never a concrete backend implementation. Concrete backends implement that contract and report events through a defined interface. Avoid circular dependencies and exposure of native handles to application code. Select the concrete backend at build time.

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

Use consistent names: `Create`, `Destroy`, `Set_*`, `Get_*`, `Is_*`, `Has_*`, `Add_*`, `Remove_*`, `Clear`, `Show`, `Hide`, `Enable`, `Disable`, and `On_*`. Define distinct types for semantically different identifiers and indices. Use UTF-8 for public text strings; embedded NUL is rejected by the core. Callers must supply valid UTF-8. Specify layout units, sizing, expansion and event semantics independently of backend behavior.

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

The parent-child tree coordinates native resource lifetime; it does not imply ownership of the Ada object's storage. Parent destruction invalidates descendants, and finalization detaches objects safely regardless of valid scope-exit order. Closing a native window using the title bar hides it; the wrapper and its children remain alive and may be shown again. The event loop returns when no windows remain visible. Explicit Destroy and automatic Finalize invalidate wrappers and release resources. Modal dialog close cancels the modal session without destroying the dialog. Unexpected external native destruction must eventually invalidate wrappers as well; notification-based invalidation is not implemented yet, so native resources must be destroyed through NAT. Release each native resource exactly once. Never dispatch to a destroyed object or a previous incarnation of a recreated object. Account explicitly for delayed native destruction and callbacks.

The registry uses stable Ada object addresses for bound wrappers and parent-child relationships, and native handles for backend resources. Explicit Destroy failure preserves the retryable live handle and any surviving wrappers; a failed parent destruction may already have removed some descendants. Automatic Finalize uses the same Destroy mechanism. Successful backend cleanup during finalization is a required invariant: a failure at scope exit may leave an invalid wrapper address in the registry, so continued GUI use after such a failure is unsupported. Do not introduce a retired-object recovery mechanism for this exceptional case. Finalization must occur on the session owner task.

### Events and concurrency

Use discriminated records for typed internal event data where appropriate. Preserve virtual event operations in the public API. Validate event target identity and lifetime before dispatch. Define the behavior of programmatic changes, nested events, destruction during callbacks and callback exceptions.

Respect native GUI thread requirements. Establish one GUI owner task per application session, on the required platform thread. Do not introduce a separate GUI task merely because Ada supports tasking. Use protected objects only for genuine cross-task synchronization; do not hold protected locks while invoking application callbacks. Define a safe cross-task handoff before supporting background GUI updates.

### Contracts and invariants

Use `Pre`, `Post`, predicates, quantified expressions and `Type_Invariant` where they clarify and enforce meaningful contracts. Keep invariants valid at their defined checking boundaries, including exception paths. Essential lifetime, thread and resource checks must remain effective when assertions are disabled. Contracts supplement, rather than replace, safe implementation.

## 5. Backend — Portability

Define a small, explicit contract using limited interfaces, abstract operations and dispatching. Prefer typed operations such as `Set_Width` over generic property IDs or untyped payloads. Keep native resources and platform-specific workarounds inside concrete backends. Use native controls and layouts rather than a custom renderer.

Every conforming backend must implement the documented public semantics. Do not silently substitute unrelated widgets or silently ignore mandatory operations. Report unsupported operations during development explicitly. A backend is not conforming until its required tests pass.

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
