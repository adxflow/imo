# ADX — Ada Development Principles

> Simple by design. Safe by construction. Built to last.

## 1. Purpose

IMO is a long-lived business application, not a short-lived CRUD prototype. Its source must remain understandable, maintainable and independently usable for decades, with or without AI-assisted development.

This guide describes a shared development method suitable for IMO, NAT, WAWI and other independent ADX projects. It does not impose a common runtime framework or change any project's architecture.

For IMO, [DESIGN.md](DESIGN.md) and [AGENTS.md](AGENTS.md) define the current architecture and repository-specific rules. [DESIGN_AWS.md](DESIGN_AWS.md) is a proposed future architecture, not an implemented migration. This guide complements those documents; it does not silently replace their decisions.

## 2. Ada as a correctness boundary

Use the language and compiler to enforce as many meaningful rules as possible. Prefer standard Ada and GNAT/GPRbuild. Retain the project's Ada language version (currently Ada 2012 for IMO) unless an upgrade is explicitly justified and verified.

| Language feature | Purpose |
| --- | --- |
| Strong and constrained types | Express business values and reject incompatible assignments or invalid ranges |
| Private types and private children | Hide representation and control access |
| Limited types | Prevent unwanted copying of stateful objects |
| Tagged types and private extensions | Provide well-defined object behavior and controlled specialization |
| Abstract tagged limited private types | Share state and contractual operations where genuine polymorphism is needed |
| Limited interfaces | Define implementation-independent operation signatures |
| Explicit overriding / not overriding | Detect unintended primitive declarations and mismatched overrides |
| Class-wide template methods | Enforce common operation sequences before dispatching to implementation hooks |
| Generics | Reuse proven algorithms without duplicating implementation logic |
| Records and Ada containers | Represent typed data and detached snapshots simply |
| Decimal fixed-point types | Express monetary values and quantities with deliberate precision and rounding |
| Protected types | Coordinate shared state where concurrent access is actually required |
| Limited_Controlled | Manage resources that require deterministic cleanup |
| Contracts | Express meaningful preconditions, postconditions and invariants |

These facilities reduce errors; they do not prove that business requirements are correct. A limited interface enforces compatible signatures and required implementations, not semantic equivalence. Contract tests must verify the behavior of each implementation.

Essential business integrity, input validation and authorization must not depend on assertions being enabled. Contracts supplement appropriate runtime checks; they do not replace them.

## 3. Specifications are contracts

An ADS file defines what a package promises; its ADB file defines how it delivers that promise.

- Design the simplest prospective client code before implementation.
- Keep public signatures, types, ownership, failure behavior and semantic expectations clear.
- Keep public specs independent of concrete storage providers, native GUI handles and representation details where possible.
- Keep dependencies private when they are implementation details. Use private with, private types and child packages as appropriate.
- Preserve public source compatibility and business behavior unless an intentional change has been approved. A public record, type alias, inherited operation and documented exception are part of the contract too.
- Add a new operation only for a real use case. Do not duplicate operations already available in Ada containers or existing public packages.
- Prefer focused, small packages. Do not split coherent code into artificial layers or files solely to satisfy a naming scheme.

Privacy enables representation changes; it is not a guarantee of ABI compatibility or recompilation-free changes. Recompile dependent Ada units when needed.

### Consistent API vocabulary

Follow established project conventions; use English business identifiers and consistent operation names. For the existing IMO business objects:

```text
Object: Create, Open, Save, Delete, Get_*, Set_*
List:   Load, Clear, Count, Is_Empty, native for-of iteration
```

Save inserts or updates according to the object's established identity semantics. It is not a second, competing Update API. A list is a detached snapshot; clearing it never deletes business entities. Do not introduce operations or parameters purely for symmetry when they do not make business sense.

Use examples to make these contracts concrete. An example should read like ordinary client code, not expose internal framework details.

## 4. Composition, inheritance and reuse

Use the simplest suitable mechanism:

1. Ordinary procedures, functions, records and packages for straightforward computation and data.
2. Composition and private helpers for local reuse.
3. Ada generics for proven, type-safe repetition.
4. Tagged types and inheritance for actual common behavior and meaningful subtype relationships.
5. Interfaces or abstract types for genuine substitutable implementations.

An abstract type is useful when implementations need common data or behavior; a limited interface is useful when only a contract is shared. A concrete private type is often simpler when there is just one implementation. Do not make every entity abstract or introduce a universal object hierarchy without a demonstrated benefit and review.

Keep inheritance shallow. A Building belongs to a Property; it is not a subtype of Property. Prefer composition for relationships and independent responsibilities.

If a class-wide template method is used to implement a mandatory sequence, keep implementation hooks private where feasible and test that the sequence cannot be accidentally bypassed. Class-wide operations are not overridable primitive operations.

Use generics internally to remove duplicated CRUD algorithms or other genuinely repeated logic. Instantiate them with clear types and meaningful operations rather than elaborate lists of hooks. Do not move business-specific rules into a generic solely to make all packages look identical.

Avoid speculative factories, registries, service locators, ORM systems, untyped property bags and universal managers. Do not add a separate code generator unless repetition cannot be addressed simply with Ada itself and there is a concrete maintenance benefit.

## 5. Business integrity and resource safety

- Keep authoritative business validation in one place. Frontend field checks improve usability but are not the authority.
- Preserve identity, valid parent relationships, session semantics and restrictions on deletion. Do not confuse an Ada object's lifetime with the lifetime of a saved entity.
- Make persistent changes explicit. Finalizers may release owned resources; they must never implicitly save or delete business data.
- Define success and failure behavior before implementing an operation. Avoid publishing partially loaded lists, invalid identities, or incomplete local state after failed writes.
- Specify ownership, initialization, shutdown and exceptional cleanup. Avoid uncontrolled access types and unnecessary heap allocation or aliased references.
- Use decimal fixed-point calculations and explicit units, date conventions and rounding rules for financial and metering data. Test rounding boundaries and historical calculations.
- Protect durable data: preserve schema compatibility where practical, and test any required migration and reopen behavior. Never clear persistent storage on initialization or shutdown.
- Design multi-entity financial operations with explicit atomicity and recovery requirements. A set of separate successful SQL calls is not automatically an atomic business operation.
- Keep SQL identifiers controlled and bind or correctly encode values according to the approved database interface. Do not weaken existing protections.
- Establish task ownership and synchronization before claiming concurrency safety. Protect the full integrity-critical check-and-write sequence where necessary; individual locked driver calls alone do not ensure business consistency.

Keep optional native dependencies behind appropriate private boundaries. Memory storage, the application and its public tests must remain usable without GUI or external database libraries where the architecture requires it.

## 6. AI-assisted development workflow

Treat any AI-generated code as ordinary maintained source code. The same standards apply to human and AI contributions.

For each nontrivial change:

1. Read the actual current files, repository instructions, relevant design decisions and existing tests. Do not rely solely on memory of earlier conversations or on proposed architecture documents.
2. Understand the business requirement and identify the affected public contract, invariants and dependencies.
3. Make the smallest coherent change that solves the requirement. Reuse an existing helper or pattern before introducing a new abstraction.
4. Preserve unrelated behavior. Avoid drive-by refactoring, unnecessary package renaming, whitespace churn and changes outside the requested scope.
5. Add or update a focused test and, where useful, a runnable public API example. Prefer synthetic test data.
6. Compile the exact changed sources and verify the relevant targets and dependencies. Treat new warnings as issues to investigate, not as instructions to suppress warnings.
7. Run focused tests followed by the applicable regression suites. Check successful behavior and error paths, not only build success.
8. Inspect the complete diff, including unexpected files and public signature changes. Document non-obvious decisions and update relevant documentation. Commit a coherent change with a descriptive message.

If an intended solution conflicts with the approved architecture, stop and explain the proposed deviation. Review it deliberately rather than silently changing the contract or introducing a workaround that violates dependency rules.

Fix the root cause of a compiler error. Do not casually remove limited, private, abstract, overriding, checks or other useful language constraints just to get a successful compilation.

## 7. Verification strategy

### Compiler

Use the project's GPR files as the source of build configuration. For IMO use the established Ada 2012, warning and assertion options. Compile affected targets with assertions enabled and disabled; do not make validation depend on a debug-only assertion.

Avoid globally disabling checks or hiding warnings. Any justified local suppression must be narrow, documented and supported by review and tests.

### Tests

| Level | Verification goal |
| --- | --- |
| Public API and examples | Real client usage and operation semantics |
| Business rules | Valid and invalid inputs, relationships and boundary cases |
| Object lifetime | Initialization, stale sessions, explicit saves, deletes and cleanup |
| Lists and snapshots | Empty/filtered/reloaded lists, independent snapshots and failed loads |
| Storage conformance | Same public behavior for each supported storage implementation |
| Persistence | Save, close, reopen, exact values, failures and applicable migrations |
| Frontend | Correct public API integration, field feedback and relevant native behavior |
| Regression | Previously fixed defects and previously approved business workflows |

Do not require every tiny helper to have its own artificial test hierarchy. Prioritize externally observable behavior and serious failure paths. A reported bug is a good candidate for a focused regression test.

### Current IMO commands

From the repository root, use the existing project scripts where applicable:

```sh
./build.sh
./tests/run.sh
./tests/run-sqlite.sh
./tests/run-gui.sh
```

The SQLite suite requires its development dependency, and GUI tests use the documented NAT configurations. For native frontend changes, additionally verify the affected GTK, wxWidgets or Win32 build and interaction where the environment supports it. Keep test runner and GPR main lists synchronized when adding tests. These commands are references to the project's established workflow, not a claim that they have been run for this document.

If a compiler, library, platform or display is unavailable, state exactly what could not be verified and provide the relevant command for reproduction. Never claim successful compilation, test execution or native GUI validation without observing it. Distinguish documentation-only changes, compilable source, tested behavior and production readiness.

## 8. Documentation and project knowledge

| Document | Responsibility |
| --- | --- |
| DESIGN.md | Current approved architectural and business design |
| AGENTS.md | Repository-specific instructions for human and AI development |
| DEVELOPMENT.md | Long-term engineering and verification method |
| README.md | Actual project status, setup, building and public usage |
| Alternative design documents | Explicit proposals and architectural experiments, not automatic migration instructions |
| Examples and tests | Executable examples and behavioral contracts |

Document why a decision was made, especially for constraints that are not obvious in code. Avoid restating every line of source in comments.

Keep source readable without a conversation history, AI service or external proprietary generator. Use ordinary Ada files, standard containers and familiar GPR projects. If code generation is later approved, retain reproducible generator inputs and clearly distinguish generated files from handwritten logic.

Keep third-party code and native dependencies identifiable. Record source versions, local patches and applicable licenses. Review licenses before copying source code from reference projects.

## 9. Git and long-term maintenance

- Prefer small, reviewable commits with specific messages and a known base. Preserve the user's main-branch workflow.
- Create a backup branch or milestone before an approved major architectural migration. Do not rewrite existing history or delete branches without authorization.
- Preserve existing tests and historical designs. Update the approved design and repository instructions when a new architecture is deliberately adopted.
- Keep unrelated edits, machine-specific build outputs, credentials and real tenant or financial data out of commits.
- Keep public API changes intentional and documented. Prefer compatibility or explicit migration guidance when external clients already exist.
- Maintain independence between IMO, NAT, WAWI and DB libraries. Share engineering conventions rather than turning them into a single mandatory application framework.

### Definition of done

- [ ] The actual requested behavior is implemented, without unrelated changes.
- [ ] Existing public contracts and business rules are preserved or an approved change is documented.
- [ ] Ownership, lifecycle, failure paths and dependencies have been reviewed where relevant.
- [ ] Applicable builds and tests pass, or unverified targets and blockers are explicitly reported.
- [ ] New regressions have focused tests where practical; test and build configuration is consistent.
- [ ] The final diff is small enough to understand and contains no unintended or sensitive files.
- [ ] Documentation accurately reflects the implementation and verification status.
- [ ] The commit, when requested, is verified on the intended branch.

For documentation-only work, validate the content and the actual committed file rather than running unrelated application tests.

## 10. Guiding questions

Before adding or changing code, ask:

- Can Ada express this requirement directly with a type, package, contract or existing language feature?
- Can the compiler detect mistakes introduced by this design?
- Do the tests verify the business semantics that the compiler cannot know?
- Can I change this implementation without unnecessarily changing its clients?
- Is the code simple enough for another developer to understand ten years from now, without AI assistance?

**The goal is not maximum abstraction or maximum code generation. The goal is simple, predictable, robust Ada software that keeps its value over decades.**
