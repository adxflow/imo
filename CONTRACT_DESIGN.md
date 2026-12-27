# ADX — Contract-Driven Ada Development

> Design by Contract. AI-assisted implementation. Compiler-verified structure. Test-verified behavior.

## 1. Purpose

ADX develops independent, long-lived Ada applications and libraries, including IMO, NAT and WAWI. The objective is software that remains understandable, robust and maintainable for decades, with or without AI assistance.

The central idea is to express the agreed requirements as Ada contracts wherever practical. The developer and AI agree on the contract first; the implementation then has to satisfy it. The compiler, runtime checks and regression tests provide independent feedback.

This document complements [DEVELOPMENT.md](DEVELOPMENT.md). For IMO, [DESIGN.md](DESIGN.md) and [AGENTS.md](AGENTS.md) remain the approved architecture and development instructions. [DESIGN_AWS.md](DESIGN_AWS.md) is a future architecture proposal. This guide does not implement that migration, change the public API or require a universal object framework.

## 2. Five core language facilities

| Facility | Purpose |
| --- | --- |
| Strong Typing | Express business values and restrict invalid combinations |
| Private and Limited Types | Protect representation, ownership and object identity |
| Abstract Tagged Limited Private | Define extensible object contracts with shared state and behavior |
| Pre'Class and Post'Class | Express inherited behavioral expectations for primitive operations |
| Type Invariants | Express the consistency of objects at defined language boundaries |

Use these facilities where they communicate real requirements. Plain records, ordinary functions and standard containers remain the simplest choice for many tasks. Limited interfaces, generics, controlled resources and protected objects complement the five facilities where appropriate.

## 3. The four levels of verification

```text
             Business requirements
                       |
                       v
        Ada package specifications (.ads)
        Types / operation signatures / semantics
                       |
                       v
          AI-assisted implementation (.adb)
                       |
                       v
         +-------------+-------------+
         |             |             |
      Compiler      Runtime       Tests
      Structure     Contracts      Behavior
         |             |             |
         +-------------+-------------+
                       |
              Review and feedback
```

| Level | What it establishes |
| --- | --- |
| Compile-time | Type compatibility, visibility, legal declarations, abstract operations, overriding and other Ada structural rules |
| Runtime language checks | Range, index, discriminant and other enabled language-defined checks |
| Runtime contracts | Enabled preconditions, postconditions, predicates and type invariants at their applicable check points |
| Executable tests | Business semantics, failure handling, integration, durability and regressions |

No level alone proves the application correct. A successfully compiled interface does not guarantee that its implementation respects business policy. Contract checks are not a formal proof and do not guarantee that every execution has been tested. Where useful, formally analyze suitable computation packages with SPARK and specify the scope of any established proof.

## 4. Strong typing: value contracts

Use appropriate Ada types and subtypes instead of repeating manual conversions and range checks throughout client code.

Illustrative declarations:

```ada
type Id_Type is range 0 .. Long_Integer'Last;
No_Id : constant Id_Type := 0;

subtype Saved_Id_Type is
   Id_Type range 1 .. Id_Type'Last;

type Area_Type is delta 0.01 digits 12;

subtype Positive_Area_Type is
   Area_Type range 0.01 .. Area_Type'Last;
```

These examples do not replace the existing IMO.Types declarations. Retain the approved universal Id_Type and precision conventions. Introduce narrower subtypes only where the restricted domain is actually required. A nonzero identifier does not prove that the entity exists, has the correct entity kind or belongs to the active store.

Choose derived types when incompatible quantities must not be mixed; use subtypes when a restriction of the same type is intended. Use decimal fixed point and explicit rounding rules for monetary calculations. Validate external data before conversion at the boundary. Do not silently clamp invalid values or suppress language checks to accept them.

## 5. Private and limited types: representation contracts

A public package specification is a business contract, not an exposure of internal storage.

```ada
type Building_Type is tagged limited private;
```

Private types keep clients from depending on internal fields. Limited types prevent ordinary copying and assignment of stateful handles where inappropriate. Use ordinary nonlimited records for detached data snapshots that are deliberately copyable.

Keep native handles, connection details, editable state and storage mappings out of public specifications where possible. Private children and private with clauses are useful encapsulation mechanisms. Prefer shallow, intentional dependency graphs.

Limited types do not by themselves establish resource ownership or concurrency safety. Document ownership, aliases, lifetime, shutdown and failure semantics. Privacy provides source-level encapsulation, not an assurance of binary compatibility or recompilation-free changes.

## 6. Abstract object contracts

An abstract tagged limited private type is a useful candidate when there are genuine substitutable implementations and common state or behavior. A limited interface is appropriate when only an operation contract is shared. A concrete private type is simpler when there is no need for extensibility.

An abstract type cannot be instantiated directly. A concrete descendant must implement inherited abstract primitives that remain unimplemented; use explicit overriding indicators. Do not create inheritance hierarchies merely because two business entities are related.

The object contract may describe common identity, lifecycle and storage behavior. It need not introduce a universal Object_Type in every project or require every entity to be abstract.

## 7. Pre'Class and Post'Class: behavioral contracts

For primitive operations of tagged types, class-wide contracts express rules that apply across descendants. Ordinary Pre and Post aspects express specific operation conditions. Consider inheritance semantics when reviewing overriding.

The following is an illustrative, standalone design sketch, not an existing IMO package or a compiler-verified implementation:

```ada
package Contract_Example is

   type Id_Type is range 0 .. Long_Integer'Last;
   No_Id : constant Id_Type := 0;

   type Object_Type is abstract tagged limited private
     with Type_Invariant'Class => Has_Valid_State (Object_Type);

   function Has_Valid_State
     (Item : Object_Type) return Boolean;

   function Is_Current
     (Item : Object_Type) return Boolean is abstract;

   function Get_Id
     (Item : Object_Type) return Id_Type;

   procedure Save (Item : in out Object_Type) is abstract
     with
       Pre'Class  => Is_Current (Item),
       Post'Class => Is_Current (Item)
                     and then Get_Id (Item) /= No_Id
                     and then
                       (Get_Id (Item)'Old = No_Id
                        or else Get_Id (Item) = Get_Id (Item)'Old);

private

   type Session_Type is new Natural;
   No_Session : constant Session_Type := 0;

   type Object_Type is abstract tagged limited record
      Id      : Id_Type := No_Id;
      Session : Session_Type := No_Session;
   end record;

end Contract_Example;
```

This example assumes:

- Get_Id is a total, side-effect-free observer that returns No_Id for an unassigned identity. The actual existing IMO Get_Id behavior is not changed by this example.
- Is_Current checks whether the handle is bound to the active application session and returns False for unbound or stale objects.
- Has_Valid_State checks only structural consistency: an unbound handle must not contain a saved identity. New, existing, and stale handles can be structurally valid.
- A successful Save assigns an identity to a new object; subsequent saves retain an existing identity. Other business conditions must still be checked in the implementation.

In class-wide inheritance, applicable enabled class-wide preconditions provide alternative acceptable entry conditions (logical OR), whereas applicable enabled class-wide postconditions must all hold (logical AND). Review overrides for substitutability; do not make a valid base-type client call invalid merely because a different implementation is selected. Specific Pre and Post aspects have different inheritance and dispatch semantics.

Use short-circuit conditions for guarded observers. Use 'Old on an appropriate scalar or other safely copyable value, not on an entire limited resource. Contracts must not mutate objects, persist data, acquire resources, block on I/O or hide required work. Do not assume a contract will always be evaluated.

### Template methods and mandatory checks

A non-dispatching class-wide wrapper can enforce a common sequence and call a private dispatching hook:

```ada
procedure Save (Item : in out Object_Type'Class)
  with Pre => ...,
       Post => ...;
```

This abbreviated alternative uses ordinary Pre and Post because a class-wide parameter does not make the wrapper an overridable primitive. Use Pre'Class and Post'Class on appropriate tagged primitive operations, not on every procedure that happens to accept a class-wide parameter.

For a common sequence that must always be enforced, use ordinary executable checks in the wrapper before invoking a private implementation hook. Keep essential validation in effect even if assertion checking is disabled. Choose a coherent primitive or wrapper model for each contract; do not expose competing Save operations with ambiguous meanings.

## 8. Type invariants: state contracts

A type invariant describes a valid representation at the Ada-defined points where invariant checks occur. An inherited class-wide invariant can express a condition common to a tagged hierarchy. Place Type_Invariant'Class on the appropriate private type or private extension declaration, using a meaningful observer if the representation is hidden.

For the example above, the intended structural rule is:

```ada
function Has_Valid_State
  (Item : Object_Type) return Boolean is
  (Item.Id = No_Id or else Item.Session /= No_Session);
```

Invariants may allow transient internal states during an operation. They are checked at defined language boundaries, not continuously on every assignment. They do not automatically repair state or roll back an incomplete operation.

Keep invariants small, deterministic and free of database queries, expensive computation or side effects. An object's structural validity is distinct from current session validity, entity existence and relational database integrity. A default unbound object should satisfy the invariant; a stale object can satisfy it while being rejected by a persistence operation.

Use Type_Invariant for appropriate concrete private types and Type_Invariant'Class for appropriate tagged type hierarchies. Do not specify a specific Type_Invariant on an abstract type. Verify syntax, inheritance, initialization and the actual check points with the selected Ada version and compiler.

## 9. Business contracts and assertion policy

Essential business requirements remain enforced in executable code regardless of assertion policy:

- Required parent relationships and valid active store/session.
- Explicit Save and Delete semantics.
- Valid names, field values, dates and quantities.
- No invalid references or removal of still-referenced entities.
- Correct rounding, identity allocation and persistence.
- Defined failure behavior and atomicity where required.

Preconditions describe caller obligations; postconditions describe guarantees on normal completion, not exception paths. Document and test what happens after an exception. Verify data integrity and rollback before publication of a new identity or changed state. A failed postcondition cannot undo a database commit.

For expected user-input failures, preserve useful domain errors and UI feedback. Do not rely solely on an Assertion_Error raised by a precondition. Do not introduce side-effecting assertions or blanket suppression of checks.

Compile and test with contract checking enabled and with the supported production assertion policy. Assertions-disabled tests must actively verify essential checks (for example via explicit test conditions and failure reporting that do not disappear with pragma Assert). A release build must not lose necessary validation.

## 10. Contract tests and AI-assisted implementation

For each new or changed public operation:

1. Agree on the public ADS declaration, its permitted inputs, results, errors and side effects.
2. Choose the simplest Ada mechanism that expresses the contract.
3. Write executable usage examples and behavior-focused tests, including negative cases.
4. Implement the smallest coherent ADB change, using existing project patterns.
5. Compile all affected units with the actual GPR configuration; fix causes instead of weakening the contract to silence an error.
6. Verify implementations through the same public behavior tests where substitution is supported.
7. Run regression tests under the required assertion modes and inspect the complete diff.
8. Report actual results and commit the reviewed change when requested.

For IMO, representative contract tests cover new, existing, unbound and stale handles; identity stability; parent validation; restricted deletion; detached lists; failed Save/Delete; persistence across reopen; and exact numeric calculations. Memory and persistent storage should expose the same documented business semantics.

For NAT, representative contracts concern resource lifetime, parent/child ownership, initialization, widget validity, and consistency across native implementations. WAWI can use the same method for its own business rules without depending on IMO.

The AI must not silently change a signature, weaken a contract or rewrite architecture merely to make generated code compile. If the agreed contract is wrong, review it with the developer and update affected tests and documentation deliberately.

## 11. Reference material

- Ada 2012 Reference Manual: [6.1.1 Preconditions and Postconditions](https://ada-rapporteur-group.github.io/ARM/Ada_2012/RM-6-1-1.html)
- Ada 2012 Reference Manual: [7.3.2 Type Invariants](https://ada-rapporteur-group.github.io/ARM/Ada_2012/RM-7-3-2.html)
- [DEVELOPMENT.md](DEVELOPMENT.md) — common Ada engineering and verification method.
- [DESIGN_AWS.md](DESIGN_AWS.md) — proposed AWS-inspired business package and object architecture.

This document does not introduce any application source, mandatory runtime framework or new build dependency. The snippets illustrate design choices for a later reviewed prototype; they are not claimed to have been compiled or implemented in IMO.

## 12. ADX development philosophy

Human and AI agree on the business contract. Ada expresses as much of the contract as practical. The implementation satisfies it. The compiler verifies structural legality, runtime checks observe declared conditions, and tests verify meaningful business behavior.

**The objective is not maximum contract density or maximum abstraction. It is to make incorrect implementations difficult to write, easy to detect and safe to correct, while keeping the application understandable for decades.**
