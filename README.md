# IMO — Immobilienverwaltung

> Simple by design. Safe by construction. Built to last.

IMO is an independent property management application written in Ada (planned). The project follows the architecture philosophy of NAT and establishes a consistent approach for future ADX business applications, including WAWI (Warenwirtschaft).

## Architecture

| Area | Responsibility |
| --- | --- |
| Public | Simple, strongly typed application API |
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
```

IMO is the application, not its GUI or database. The intended default configuration uses Memory storage and standard Ada only. SQLite and a NAT-based GUI can be added independently.

## Planned API

Application: Initialize, Is_Initialized, Shutdown.

### Object API

Create, Open, Save, Delete, Get_* and Set_*.

Illustrative example — not yet implemented:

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

Load, Clear, Count, Is_Empty and native Ada element iteration. Each applicable business package provides an object and a list type, for example Haus_Type and Haus_List_Type.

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

Lists contain read-only snapshots, Load replaces their contents, and Clear never deletes business entities. The API is a design target; iterator implementation is not yet available.

## Planned capabilities

- Properties and rental units
- Tenants and rental agreements
- Rent and payments
- Invoices and costs
- Meters, readings and consumption
- Operating-cost and heating-cost statements
- Optional persistent backend and native desktop frontend

## Project status

Architecture and documentation phase. No source code, build project, database or executable is available yet. API snippets and the planned modules are design proposals, not implemented features.

Target: Ada 2012, GNAT and GPRbuild, with no external library required for the default Memory configuration.

## Documentation

- [DESIGN.md](DESIGN.md) — architecture, object model, dependency rules and evolution.
- [AGENTS.md](AGENTS.md) — development and architectural conventions.

Related project: NAT (Native Ada Application Toolkit), the intended optional desktop GUI toolkit.
