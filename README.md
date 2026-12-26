# IMO — Immobilienverwaltung

> Simple by design. Safe by construction. Built to last.

IMO is an independent property management application written in Ada. The project follows the architecture philosophy of NAT and establishes a consistent approach for future ADX business applications, including WAWI (Warenwirtschaft).

## Architecture

| Area | Responsibility |
| --- | --- |
| Public | Simple, strongly typed application API |
| Model | Independent shared types, records and vectors |
| Core | Business rules, relationships, validation and calculations |
| Backend | Replaceable data storage through a typed contract |
| Frontend | Optional desktop GUI, CLI or API |

```text
Frontend (optional)
        |
      Public
        |
       Core
        |
      Backend
        ^
   Memory / SQLite

Public, Core, Backend
        |
      Model
```

Model defines the shared data structures in IMO.Model.Types, IMO.Model.Properties, IMO.Model.Buildings and IMO.Model.Units. Core and Backend depend directly on Model; Public aliases its types and vector packages, sharing one canonical record per entity. Model needs no application initialization.

IMO is the application, not its GUI or database. The intended default configuration uses Memory storage and standard Ada only. SQLite and a NAT-based GUI can be added independently.

### Core organization

- `IMO.Core` — application context, private backend access and shared validation.
- `IMO.Core.Properties` — Property rules and storage operations.
- `IMO.Core.Buildings` — Building rules and Property relationships.
- `IMO.Core.Units` — Unit rules and Building relationships.

The public application interface is independent of this internal organization.

## Business hierarchy

```text
Property (Liegenschaft / Verwaltungsobjekt)
└── Building (Gebäude)
    └── Unit (Nutzungseinheit)
```

A Property is the economic management object and may have zero or more Buildings; each Building has exactly one Property. A Building may have zero or more Units; each Unit has exactly one Building. The source API uses English business names; German presentation labels can be provided by a frontend.

## Public API

Application: Initialize, Is_Initialized, Shutdown.

All business identifiers use the single Id_Type defined in IMO.Model.Types and exposed through IMO.Types, with the common No_Id sentinel. Model and Public use Id_Type directly; entity Model packages are independent of one another.

### Object API

Create, Open, Save, Delete, Get_* and Set_*.

Object API example:

```ada
IMO.Application.Initialize;

Property.Create;
Property.Set_Name ("Sonnenhof");
Property.Save;

Building.Create (Property);
Building.Set_Name ("Building A");
Building.Save;

Unit.Create (Building);
Unit.Set_Name ("Unit 1");
Unit.Set_Area (85.50);
Unit.Set_Floor (2);
Unit.Save;

IMO.Application.Shutdown;
```

The application exposes an explicitly initialized default Memory context. Business objects are prepared with Create, loaded with Open, and stored explicitly with Save. Mandatory relationships are represented by typed Create parameters. Ada reference lifetime never implicitly saves or deletes a business entity. Editable objects store only a session identifier and their record; the lifecycle is derived from Session and Id, without a separate state field.

### List API

Load, Clear, Count, Is_Empty and native Ada element iteration. Each applicable public business package provides an editable object, a subtype of its shared Model record and a list derived from the Model's standard Ada vector, for example Building_Type, Building_Record_Type and Building_List_Type.

```ada
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Application;
with IMO.Buildings; use IMO.Buildings;

procedure Main is
   Building_List : Building_List_Type;
begin
   IMO.Application.Initialize;

   Building_List.Load;

   for Building of Building_List loop
      Put_Line (To_String (Building.Name));
      Put_Line (To_String (Building.Street));
      Put_Line (To_String (Building.City));
   end loop;

   IMO.Application.Shutdown;
end Main;
```

Lists contain independent plain record snapshots using standard Ada vectors. Read their fields directly; Get_* and Set_* are methods of the separate editable objects only. Load replaces their contents; Clear and inherited vector operations never alter saved entities. Lists and extracted records remain readable after Application.Shutdown. Public record fields can be edited locally, but only the explicit Object API Save persists business changes. No custom iterator, cursor, revision or list-session mechanism is needed. Property_List.Load, Building_List.Load and Unit_List.Load return all corresponding entities. Building_List.Load (Property) and Unit_List.Load (Building) filter by a saved editable parent or a detached parent record. Core validates and filters the backend's complete lists. All entities require a nonblank name; Units require a positive area in square metres. Buildings and Units require saved parents. Parent deletion is rejected while saved children exist; parent reassignment is not supported.

## Planned capabilities

- Properties, buildings and usage units (initial implementation)
- Tenants and rental agreements
- Rent and payments
- Invoices and costs
- Meters, readings and consumption
- Operating-cost and heating-cost statements
- Optional persistent backend and native desktop frontend

## Project status

Minimal Memory-backed Property, Building and Unit hierarchy with one shared Model record per entity and native Ada vectors. IMO.Application, IMO.Properties, IMO.Buildings and IMO.Units provide explicit initialization, create/open/save/delete, typed getters/setters and iterable list snapshots with parent-based filtering. The English API deliberately replaces the initial German two-entity API. An optional NAT desktop frontend provides CRUD for properties, buildings and units. Web and CLI entry points remain stubs. No HTTP server, CLI commands, external database, transaction API or other business modules have been implemented.

### Build and run

Requires GNAT and GPRbuild:

```sh
./build.sh
./bin/property
./bin/building
./bin/unit
```

Run all tests with assertions enabled and disabled:

```sh
./tests/run.sh
```

The test runner includes the model, three entity and five Public API suites: application context, object lifecycle, validation and failed writes, list snapshots and relationship integrity. The five Public API suites require no direct Model, Core or Backend access.

The build script uses the default Memory backend and forwards additional arguments to GPRbuild. For example, to build with assertions disabled:

```sh
./build.sh -XIMO_ASSERTIONS=disabled
```

Baseline verification (2026-12-26): the developer reported a warning-free build and all eight tests passing in both assertion modes at commit `673b9fe` (previous two-entity API). The new three-level English API and nine-test suite require a fresh build and run.

Target: Ada 2012, GNAT and GPRbuild, with no external library required for the default Memory configuration.

### Optional NAT desktop frontend

The desktop frontend in `src/frontend/gui` uses only the public NAT and IMO APIs.
The pure `GUI` package is a namespace. `GUI.Main` exposes only `Run` and owns the window and navigation; child packages `Style`,
`Overview`, `Properties`, `Buildings` and `Units` implement the common style
and individual pages. `GUI_Main` is the executable entry point; the binary
remains `bin/imo_gui`. Each page owns its own list snapshots and editor state.
`GUI.Types` contains shared presentation types, `GUI.Utils` general string conversions,
and `GUI.Dialogs` confirmation dialogs bound to the shell's window. Entity-specific
formatting belongs in the relevant page package.
It provides an ADX-style desktop shell with a navy header, grouped sidebar
navigation, native menus, a live overview with four metrics and a unit table.
Liegenschaften, Gebäude and Einheiten have tables and an inline editor below the table for creating, editing and deleting
records. Clicking a row loads its fields; + Neu resets the editor. Creating a child requires selecting a saved parent; an existing
child's parent cannot be reassigned. Failed saves keep the entered values,
and deletion requires confirmation. All business validation remains in IMO.

The frontend uses the Memory backend: records are not persisted across
application restarts. The default application and tests do not depend on NAT.

NAT is included as a full source snapshot under `vendor/nat` at upstream
commit `e43bd34`, with documented local layout and GTK presentation extensions. No separate checkout, submodule, `NAT_DIR` or external
`GPR_PROJECT_PATH` is needed. See [vendor/README.md](vendor/README.md) for
provenance and update policy. Native GTK or wxWidgets system libraries are
still required for the corresponding real GUI backend.

Build using GTK 3 (requires GNAT, GPRbuild, pkg-config and GTK 3 development libraries):

```sh
./src/frontend/gui/build.sh
./bin/imo_gui
```

For wxWidgets (requires wx-config and wxWidgets development libraries):

```sh
./src/frontend/gui/build.sh wxwidgets
./bin/imo_gui
```

The mock backend can be used to compile without native GUI libraries:

```sh
./src/frontend/gui/build.sh mock
```

Manual desktop smoke test: create a property, create a building using that
property, create a unit using that building, edit each record, verify a
blank name and invalid area are rejected, navigate back to the overview and
verify the counts, total area and unit table, reset an edit using + Neu, reject deleting
a parent with saved children, then delete the unit, building and property.
Confirm restarting the application starts with empty Memory storage.

### Optional Web and CLI stubs

`src/frontend/web` and `src/frontend/cli` contain independent entry points.
They initialize the default Memory application, print a stub message and
shut down. They require no NAT or web framework.

```sh
./src/frontend/build.sh
./bin/imo_web
./bin/imo_cli
```

## Documentation

- [DESIGN.md](DESIGN.md) — architecture, object model, dependency rules and evolution.
- [AGENTS.md](AGENTS.md) — development and architectural conventions.

Related project: [NAT](https://github.com/adxflow/nat) (Native Ada Application Toolkit), the optional desktop GUI toolkit included under `vendor/nat`.
