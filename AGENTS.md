# IMO — Development instructions

Read [DESIGN.md](DESIGN.md) before changing architecture or public interfaces. It defines the initial project direction. [README.md](README.md) describes the project and its actual implementation status.

## 1. Project scope

IMO is an independent Ada application library for property management. Follow the design philosophy of NAT and the common ADX application architecture intended for IMO, WAWI and future applications.

The initial repository contains documentation only. Do not introduce source code, a database, GUI, build files or a code generator until implementation work is explicitly requested.

## 2. Mandatory dependency boundaries

- **Public**: the typed application-facing API. Public bodies may use Core; public specifications must not expose internal representations or concrete storage/frontend dependencies.
- **Core**: authoritative business rules, entity identity, validation, calculations, relationships and business transaction coordination. Depend on the abstract storage contract, never on a concrete persistent backend or a frontend.
- **Backend**: application-defined typed storage interface and substitutable implementations. The default Memory implementation must require only standard Ada. Keep concrete backend configuration at the composition boundary; do not make Core depend on SQLite or other storage implementations.
- **Frontend**: optional GUI, CLI or API. Use the Public API for all business operations. GUI integration uses NAT's public API only. Never access Core or storage directly to bypass business rules.
- Keep dependencies acyclic. The application must build and function without an external database, NAT or a frontend.
- Keep IMO and WAWI independent. Reuse conventions before extracting code; do not introduce a speculative shared framework.

Use src/public, src/core, src/backend, and separate frontend directories as needed. Do not add empty or unused packages just to mirror the planned directory tree.

## 3. Ada and API conventions

- Target Ada 2012. Prefer standard Ada packages, strongly typed operations, limited interfaces and composition over unnecessary class hierarchies or custom runtime mechanisms.
- Use direct child packages of IMO for public business concepts. Avoid redundant Domain/Public namespaces.
- Use consistent German business vocabulary, ASCII source identifiers and English operation names (Create, Open, Close, Save, Delete, Get_*, Set_*, Add_*, Remove_*, Is_*, Has_*).
- Use distinct types for distinct entity identifiers; prefer decimal fixed-point for money and explicit units/rounding for calculations.
- Hide implementation details using private types and private/internal packages where appropriate.
- Use tagged limited private types for stateful non-copyable references when justified; prefer plain values or records for value semantics.
- Do not add universal entity classes, untyped property bags, generic CRUD frameworks, factories, global managers or code generation without a demonstrated requirement and a design review.
- Keep public operations meaningful. Do not expose SQL, native handles, storage rows, internal containers or GUI selection indices as business API concepts.
- Keep user-facing text UTF-8, document relevant preconditions and ensure essential integrity checks do not depend on assertions being enabled.

## 4. Business data and lifecycle

- Application instances own independent business contexts.
- Distinguish entity identity from the lifetime of an Ada reference. Finalization and Close release handles; they never delete or implicitly save business data.
- Use explicit Save for validated changes and explicit Delete for deliberate removal where business rules allow it. Never attach automatic deletion semantics to ordinary object nesting.
- Reject invalid and cross-application references. Define handle invalidation and storage lifetime before implementation.
- Keep business rules in Core, and preserve relevant historical data. Do not derive financial identities or amounts from display strings.
- Define and test exact transaction behavior before exposing it; multi-entity operations must be atomic and failures must not leave partial changes. A Save inside a transaction must not commit the outer transaction.
- Do not claim concurrency, durability, financial correctness or backend conformance without appropriate contracts and verification.

## 5. Implementation workflow

1. Understand the business use case and write the simplest prospective Public API example.
2. Review dependencies, identities, lifetime and business invariants.
3. Implement a minimal vertical slice using Memory; introduce only the backend operations actually needed.
4. Add focused tests and a runnable example. Test failure paths and assertions-enabled/disabled builds as applicable.
5. Check documentation and report actual build/test results and limitations. Do not claim tests were run if they were not.
6. Extend the design incrementally; preserve agreed behavior unless a deliberate change is documented.

Prefer small coherent commits. Keep examples backend-independent where possible. Do not change unrelated files or rewrite history without explicit authorization. Never commit credentials, real tenant records, bank statements, private database files, or generated build artifacts. Use synthetic data for tests and examples.

If requirements conflict with DESIGN.md or require an architectural deviation, explain the proposed change and update the design deliberately rather than undermining the dependency rules.

## 6. Initial baseline

The current task is documentation only. DESIGN.md contains target designs and illustrative API sketches, not existing code or guarantees of implementation. The next implementation step should establish the minimal application foundation and its first useful Memory-backed business slice, after the API and lifetime contract are reviewed.
