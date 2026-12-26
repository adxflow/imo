# IMO — Development instructions

Read [DESIGN.md](DESIGN.md) before changing architecture or public interfaces. It defines the initial project direction. [README.md](README.md) describes the project and its actual implementation status.

## 1. Project scope

IMO is an independent Ada application library for property management. Follow the design philosophy of NAT and the common ADX application architecture intended for IMO, WAWI and future applications.

The initial implementation consists of the application foundation, typed Memory backend, properties, buildings, units and the five metering entities, list iteration, a GPR project, examples and focused tests. The optional NAT desktop client provides CRUD for all eight implemented entities; keep its build separate from the default application and the dependency-free Web and CLI stubs. Do not introduce additional business modules, a database, GUI or code generator until requested.

## 2. Mandatory dependency boundaries

- **Public**: the typed application-facing API. Public bodies may use Core; public specifications must be independent of Core and concrete storage/frontend dependencies. Expose shared Model types through subtypes and package/subprogram renamings; keep editable objects and lists in Public.
- **Model**: independent shared data types, plain untagged records and standard Ada vectors. Depend only on standard Ada, the minimal application root and other Model packages. No storage, editable handles, session logic, Core, Backend, public business packages or frontend dependencies.
- **Core**: authoritative business rules, entity identity, validation, calculations, relationships and business transaction coordination. Depend on Model and the abstract storage contract, never on public business packages, a concrete persistent backend or a frontend.
- **Backend**: application-defined typed storage interface and substitutable implementations. Use Model directly, never public business packages or Core. Use four uniform storage operations per entity: `Save_<Entity>`, `Get_<Entity>`, `Delete_<Entity>`, `Get_<Entity>_List`. List operations return all records without filters; implement business filters in Core, not in the backend. The default Memory implementation must require only standard Ada. Keep concrete backend configuration at the composition boundary; do not make Core depend on SQLite or other storage implementations.
- **Frontend**: optional GUI, CLI or API. Use the Public API for all business operations. GUI integration uses NAT's public API only. Never access Core or storage directly to bypass business rules. Keep GUI a pure namespace and the desktop shell in GUI.Main, shared presentation in GUI.Style and each entity/dashboard page in its own child package. Use GUI.Fields, GUI.Selectors, GUI.Tables and GUI.Editors for reusable field, ID-selection, table-event and editor-action presentation. Keep page-level CRUD, snapshots and entity-specific validation and formatting local to that page; GUI.Main exposes only Run and owns navigation and the window. Keep shared types and general conversions in GUI.Utils, and confirmation dialogs in GUI.Dialogs.
- Keep the bundled NAT source in vendor/nat as an identifiable upstream snapshot. Update it deliberately with upstream commit provenance and document any local patches in vendor/README.md; do not make Core, Model, Public or Backend depend on NAT. The GUI project imports the bundled NAT project directly.
- Keep dependencies acyclic. The application must build and function without an external database, NAT or a frontend.
- Keep IMO and WAWI independent. Reuse conventions before extracting code; do not introduce a speculative shared framework.

Use src/public, src/model, src/core, src/backend and src/frontend. Keep frontend sources in separate build projects outside the default IMO build. Keep the root IMO.Core limited to application context, private backend access and genuinely shared validation. Put entity-specific business rules in its matching child (IMO.Core.Properties, IMO.Core.Buildings, IMO.Core.Units); add further children only for implemented entities or use cases. Child-to-parent business validation is preferred; parent deletion checks inspect the typed backend snapshot to avoid circular Core dependencies. Do not add empty or unused packages just to mirror the planned directory tree.

## 3. Ada and API conventions

- Target Ada 2012. Prefer standard Ada packages, strongly typed operations, limited interfaces and composition over unnecessary class hierarchies or custom runtime mechanisms.
- Prefer `with ...; use ...;` in Public business package specifications and use unqualified imported names when unambiguous. Keep Model subtype and renaming targets explicitly qualified when exposing the same names in Public.
- Use direct child packages of IMO for public business concepts. Avoid redundant Domain/Public namespaces.
- Use consistent English business vocabulary, ASCII source identifiers and English operation names (Initialize, Shutdown, Create, Open, Save, Delete, Get_*, Set_*, Add_*, Remove_*, Is_*, Has_*).
- Standardize the Object API: Create, Open, Save, Delete, Get_* and Set_*; Save handles insertion and update. Define each plain business record and vector once in Model. Expose that record and vector via subtype and package renaming in the respective public business package, alongside a private editable object and vector-derived list (e.g. Building_Type, Building_Record_Type and Building_List_Type in IMO.Buildings). Keep object getters and setters in Public only. List elements are detached records; read their public fields directly (use To_String for unbounded strings). Preserve public record equality via renaming of the Model equality operator.
- Standardize the List API: Load, Clear, Count, Is_Empty and native Ada `for ... of` iteration. Load replaces the list with a current snapshot on success; a new list is empty; Clear never deletes business entities. Failed loads must not expose partial contents.
- Implement lists using Ada.Containers.Vectors and a null record extension, inheriting Clear, Is_Empty and native iteration. Implement Load and Count. Standard vector operations and public record fields can modify local snapshots only. No own cursor, iterator, revision or list-session mechanisms. Lists and extracted records remain readable after Shutdown and subsequent Initialize; Load requires an active context. Use standard container tampering behavior, not a custom public collection framework. Edit persisted data through a separate object opened by identity. Support typed relation-based Load filters with Core validation of the current identity; a detached record alone cannot prove validity in another store.
- Use one universal Id_Type from IMO.Model.Types (public alias IMO.Types) for all business identifiers in Model, Public, Core and Backend; No_Id (zero) is an unassigned identity. Do not introduce entity-specific ID subtypes or derived ID types. Validate entity and store context in Core. Keep each entity Model package independent of other entity Model packages. Prefer decimal fixed-point for money and explicit units/rounding for calculations.
- Hide implementation details using private types and private/internal packages where appropriate.
- Use tagged limited private types for stateful non-copyable references when justified; prefer plain values or records for value semantics.
- Do not add universal entity classes, untyped property bags, generic CRUD frameworks, factories, global managers or code generation without a demonstrated requirement and a design review.
- Keep public operations meaningful. Do not expose SQL, native handles, backend storage or GUI selection indices as business API concepts; detached standard Ada vectors are permitted.
- Keep user-facing text UTF-8, document relevant preconditions and ensure essential integrity checks do not depend on assertions being enabled.

## 4. Business data and lifecycle

- Use IMO.Application.Initialize, Is_Initialized and Shutdown for the explicitly managed default context. Do not require ordinary clients to declare or pass an Application_Type. Default to Memory. Keep context management encapsulated; do not implicitly initialize the application or introduce an unnecessary multi-instance framework.
- Derive the editable object's lifecycle from its Session and Data.Id; do not store a separate State_Type or state field. No_Session means unbound, current Session with No_Id means a new object, current Session with a nonzero Id means an existing object, and an older Session means stale. Create and Open bind an unbound object, successful Save of a new object assigns a nonzero identity, and successful Delete clears both record and session. Preserve state on errors and define rollback behavior.
- Distinguish entity identity from the lifetime of an Ada reference. No public entity Close operation. Finalization, if needed, releases internal resources only; never delete or implicitly save business data when an Ada object leaves scope.
- Express mandatory relationships through typed Create parameters (e.g. Property.Create, Building.Create (Property), Unit.Create (Building), or the planned Lease.Create (Unit, Tenant)). A required parent must not be optional. Validate saved identity and the active context at runtime and revalidate at Save. Use typed identities internally, not the lifetime of an Ada parent reference.
- Treat Property as the independent economic management object. Each Building requires exactly one saved Property and each Unit exactly one saved Building; both child types retain parent identity, and parent deletion is restricted while saved children exist. Use Name on Property, address on Building and positive Area on Unit. Do not add a separate cadastral or ownership model until requested.
- Keep building and unit meters and readings separate; share configurable Metertypes. Apply date, reading and restricted-deletion rules from DESIGN.md in the matching Core packages.
- Use explicit Save for validated changes and explicit Delete for deliberate removal where business rules allow it. Never attach automatic deletion semantics to ordinary object nesting.
- Reject storage operations outside an initialized context and invalid, stale or cross-application references. Use the small session identifier only for editable objects at identity and storage boundaries. Local non-identity getters/setters, records and lists do not perform session checks.
- Keep business rules in Core, and preserve relevant historical data. Do not derive financial identities or amounts from display strings.
- Define and test exact transaction behavior before exposing it; multi-entity operations must be atomic and failures must not leave partial changes. A Save inside a transaction must not commit the outer transaction.
- Do not claim concurrency, durability, financial correctness or backend conformance without appropriate contracts and verification.

## 5. Implementation workflow

1. Understand the business use case and write the simplest prospective Public API example.
2. Review dependencies, identities, lifetime and business invariants.
3. Implement a minimal vertical slice using Memory; introduce only the backend operations actually needed.
4. Add focused tests and a runnable example. Verify that Model works without Application.Initialize and that Public and Model share identical record, ID and vector types. For lists, cover empty, filtered, reloaded and cleared snapshots, native iteration, independent vector edits, and detached list and record readability across application sessions. Test failure paths and assertions-enabled/disabled builds as applicable.
5. Build with `./build.sh` and run `./tests/run.sh` to verify all tests in both assertion modes. Keep the runner and GPR main list in sync when adding tests. For GUI changes also build the optional mock-backend component/page smoke test (see README) and check the native GUI when available. Check documentation and report actual build/test results and limitations. Do not claim tests were run if they were not.
6. Extend the design incrementally; preserve agreed behavior unless a deliberate change is documented.

Prefer small coherent commits. Keep examples backend-independent where possible. Do not change unrelated files or rewrite history without explicit authorization. Never commit credentials, real tenant records, bank statements, private database files, or generated build artifacts. Use synthetic data for tests and examples.

If requirements conflict with DESIGN.md or require an architectural deviation, explain the proposed change and update the design deliberately rather than undermining the dependency rules.

## 6. Initial baseline

The Memory-backed Property, Building and Unit hierarchy is implemented in source with examples and tests. The developer reported all eight tests passing in both assertion modes with no compiler warnings at the previous two-entity baseline `673b9fe`; rerun the updated ten-test suite including the new metering tests. Rebuild and rerun tests after every relevant change. The five metering modules are implemented in source; consumption calculations and other business modules remain design targets.
