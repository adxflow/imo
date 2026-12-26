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

Model defines the shared data structures in IMO.Model.Types, IMO.Model.Haeuser and IMO.Model.Wohnungen. Core and Backend depend directly on Model; Public aliases its types and vector packages, keeping existing application code unchanged. Model needs no application initialization.

IMO is the application, not its GUI or database. The intended default configuration uses Memory storage and standard Ada only. SQLite and a NAT-based GUI can be added independently.

## Public API

Application: Initialize, Is_Initialized, Shutdown.

All business identifiers use IMO.Types.Id_Type (a public alias of IMO.Model.Types.Id_Type), with descriptive entity-specific subtypes such as Haus_Id_Type and a common No_Id sentinel.

### Object API

Create, Open, Save, Delete, Get_* and Set_*.

Object API example (houses and apartments):

```ada
IMO.Application.Initialize;

Haus.Create;
Haus.Set_Name ("Musterhaus");
Haus.Save;

Wohnung.Create (Haus);
Wohnung.Set_Name ("Wohnung 1");
Wohnung.Set_Flaeche (85.50);
Wohnung.Save;

IMO.Application.Shutdown;
```

The application exposes an explicitly initialized default Memory context. Business objects are prepared with Create, loaded with Open, and stored explicitly with Save. Mandatory relationships are represented by typed Create parameters. Ada reference lifetime never implicitly saves or deletes a business entity.

### List API

Load, Clear, Count, Is_Empty and native Ada element iteration. Each applicable public business package provides an editable object, a subtype of its shared Model record and a list derived from the Model's standard Ada vector, for example Haus_Type, Haus_Record_Type and Haus_List_Type.

```ada
with Ada.Text_IO; use Ada.Text_IO;
with IMO.Application;
with IMO.Haeuser; use IMO.Haeuser;

procedure Main is
   Haus_List : Haus_List_Type;
begin
   IMO.Application.Initialize;

   Haus_List.Load;

   for Haus of Haus_List loop
      Put_Line (Haus.Get_Name);
      Put_Line (Haus.Get_Strasse);
      Put_Line (Haus.Get_Ort);
   end loop;

   IMO.Application.Shutdown;
end Main;
```

Lists contain independent record snapshots using standard Ada vectors. Load replaces their contents; Clear and inherited vector operations never alter saved entities. Lists and extracted records remain readable after Application.Shutdown. Public record fields can be edited locally, but only the explicit Object API Save persists business changes. No custom iterator, cursor, revision or list-session mechanism is needed. Lists are implemented in IMO.Haeuser and IMO.Wohnungen. Wohnung_List.Load (Haus) filters by a saved house or a detached Haus_Record_Type; an unfiltered Load returns all apartments. The backend returns complete lists via Get_Haus_List and Get_Wohnung_List; Core performs house-based filtering. A Wohnung requires a saved Haus, a nonblank name and a positive area in square metres. A Haus containing saved Wohnungen cannot be deleted.

## Planned capabilities

- Properties and rental units
- Tenants and rental agreements
- Rent and payments
- Invoices and costs
- Meters, readings and consumption
- Operating-cost and heating-cost statements
- Optional persistent backend and native desktop frontend

## Project status

Minimal Memory-backed house and apartment management slice with one shared Model record per entity and native Ada vectors. IMO.Application, IMO.Haeuser and IMO.Wohnungen provide explicit initialization, create/open/save/delete, typed getters/setters, and iterable list snapshots with house-based apartment filtering. No external database, GUI, transaction API or other business modules have been implemented.

### Build and run

Requires GNAT and GPRbuild:

```sh
./build.sh
./bin/haus
./bin/wohnung
```

Run all tests with assertions enabled and disabled:

```sh
./tests/run.sh
```

The test runner includes the model, entity and Public API suites: application context, object lifecycle, validation and failed writes, list snapshots and relationship integrity. The five Public API suites require no direct Model, Core or Backend access.

The build script uses the default Memory backend and forwards additional arguments to GPRbuild. For example, to build with assertions disabled:

```sh
./build.sh -XIMO_ASSERTIONS=disabled
```

Baseline verification (2026-12-26, commit `e85982f`): the developer reported a successful GNAT/GPRbuild build on Linux, all three tests passing with assertions enabled and disabled, and both examples running successfully. The developer reported a subsequent warning-free build at commit `7522aaf`, with all three baseline tests passing again in both assertion modes. The additional Public API suites require a fresh run.

Target: Ada 2012, GNAT and GPRbuild, with no external library required for the default Memory configuration.

## Documentation

- [DESIGN.md](DESIGN.md) — architecture, object model, dependency rules and evolution.
- [AGENTS.md](AGENTS.md) — development and architectural conventions.

Related project: NAT (Native Ada Application Toolkit), the intended optional desktop GUI toolkit.
