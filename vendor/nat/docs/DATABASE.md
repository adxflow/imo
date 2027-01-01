# NAT.Database

A lightweight, database-independent Ada toolkit providing a unified, type-safe,
object-oriented SQL interface with native database backends.

NAT.Database is independent of NAT.GUI, NAT.Net and NAT.Web. Its
backend contract is defined in Ada, not by a particular database's C API.

The six native data types are `Integer_Type`, `Float_Type`, `Text_Type`,
`Time_Type`, `Binary_Type` and `Boolean_Type`. `Boolean_Type` is a subtype
of Ada Boolean. The status functions retain ordinary Boolean results.
Applications that require exact fixed-point values can store their own
numeric representation as text or scaled integers; floating-point results
may round.

## Backends

SQLite, MySQL/MariaDB and Oracle use their native database libraries.
Native is a pure Ada SQL engine; Mock is a scripted test double, not a
database. Select a backend at build time.

## Build and test

On Debian/Ubuntu install GNAT, GPRbuild and a modern SQLite development library
(SQLite >= 3.37 for the 64-bit change-count API):

```sh
sudo apt install gnat gprbuild libsqlite3-dev
./build-database.sh -XNAT_DATABASE_BACKEND=sqlite
# or ./build-sqlite.sh
./tests/database/run.sh
./bin/database/sqlite/db_hello
./bin/database/sqlite/db_crud
./bin/database/sqlite/db_transactions
```

The test script runs with assertions both enabled and disabled, like NAT.

The backend is selected **at compile time** by `NAT_DATABASE_BACKEND` in
`nat_database.gpr`. SQLite is the default; `mysql` selects the native MySQL driver,
`oracle` selects the native Oracle OCI driver, `native` selects the native Ada
SQL engine, and `mock` selects the Ada-only test double.
Each driver provides its own `NAT.Database.Backend.Selected` library-unit package
renaming and the common concrete type `Database_Type`. Only the selected
driver's source directory and linker settings are included. There is no
runtime driver selection. The examples and `test_database.adb` use the
same selected package, basic SQL and 1-based positional `?` parameters.
The common connection lifecycle (`Open`, `Is_Open`, `Close`) also dispatches
through `Connection_Type'Class`; explicit connection options remain native.

Examples create and drop their own `nat_database_...` tables. Run them on a
disposable database; SQLite opens an in-memory database by default.

### MySQL

Install a native client development package (Debian/Ubuntu example):

```sh
sudo apt install gnat gprbuild gcc pkg-config default-libmysqlclient-dev
./build-mysql.sh
```

The build script discovers `mysqlclient` or MariaDB Connector/C via pkg-config
(or the corresponding client config utility). Other installations may set
`NAT_DATABASE_MYSQL_CFLAGS` and `NAT_DATABASE_MYSQL_LIBS` explicitly. MySQL executables go in
`bin/database/mysql/`, so switching backends cannot accidentally reuse SQLite programs.

Use a **dedicated disposable, empty test schema** with `utf8mb4` and InnoDB.
For a local test server, run as a database administrator (local disposable test account):

```sql
CREATE DATABASE nat_database CHARACTER SET utf8mb4;
CREATE USER 'nat_database'@'127.0.0.1' IDENTIFIED BY 'TESTPASSWORT';
GRANT ALL PRIVILEGES ON nat_database.* TO 'nat_database'@'127.0.0.1';
```

The test runner defaults to `nat_database@127.0.0.1:3306/nat_database` with the fixed
local test password `TESTPASSWORT`, without prompting. Only use a disposable test schema:

```sh
./tests/database/run-mysql.sh
```

All settings can be overridden with environment variables, including
`NAT_DATABASE_MYSQL_PASSWORD` (an explicitly empty value is allowed). The fixed
password in the runner is public test data; never reuse it for real accounts. To run individual executables
outside the test runner, configure the environment yourself; the library's
parameterless Open defaults to schema `nat_database_test`:

```sh
export NAT_DATABASE_MYSQL_HOST=127.0.0.1 NAT_DATABASE_MYSQL_PORT=3306
export NAT_DATABASE_MYSQL_USER=nat_database NAT_DATABASE_MYSQL_DATABASE=nat_database
read -r -s -p 'MySQL password: ' NAT_DATABASE_MYSQL_PASSWORD; echo
export NAT_DATABASE_MYSQL_PASSWORD
./bin/database/mysql/db_hello
```

Applications can also call `NAT.Database.Backend.MySQL.Open` with explicit host,
user, password, database and port. The common examples and three shared conformance tests use the same test
logic (native schema fixtures where necessary). The native tests additionally exercise
matched updates, transactions, native DATETIME(6), long and NUL-containing
text, multiple live statements, reset and automatic finalization. The
adapter has no custom TLS/authentication configuration; use a local test server
for verification and configure/review transport security before remote use.

### Oracle Database (OCI)

Install GNAT/GPRbuild, GCC and the matching Linux x86-64 **Basic + SDK**
packages of [Oracle Instant Client](https://www.oracle.com/database/technologies/instant-client/downloads.html).
The OCI API target is 19c or newer. Extract the packages into the same
directory; install any runtime dependencies required by your client version
(e.g. libaio). On Linux Mint, Oracle Database Free in a Docker/Podman
container is a convenient test server; follow the
[official container instructions](https://container-registry.oracle.com/ords/ocr/ba/database/free).

```sh
export NAT_DATABASE_ORACLE_HOME=/opt/oracle/instantclient_23_26  # adjust
export LD_LIBRARY_PATH="$NAT_DATABASE_ORACLE_HOME${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
./build-oracle.sh
```

The build links `libclntsh.so` against `sdk/include/oci.h`. Other
installations may supply `NAT_DATABASE_ORACLE_CFLAGS` and `NAT_DATABASE_ORACLE_LIBS`
explicitly. Oracle executables are in `bin/database/oracle/`. Neither the OCI SDK
nor Oracle binaries are bundled.

Use a dedicated empty disposable schema in an AL32UTF8 database. Oracle
Database Free normally uses the service `FREEPDB1`, port 1521. In that PDB,
as an administrator, create a test user (choose a local test password):

```sql
CREATE USER nat_database IDENTIFIED BY "ReplaceWithTestPassword"
    DEFAULT TABLESPACE USERS QUOTA 100M ON USERS;
GRANT CREATE SESSION, CREATE TABLE TO nat_database;
```

Then run:

```sh
export NAT_DATABASE_ORACLE_HOST=127.0.0.1 NAT_DATABASE_ORACLE_PORT=1521
export NAT_DATABASE_ORACLE_SERVICE=FREEPDB1 NAT_DATABASE_ORACLE_USER=nat_database
read -r -s -p 'Oracle test password: ' NAT_DATABASE_ORACLE_PASSWORD; echo
export NAT_DATABASE_ORACLE_PASSWORD
./tests/database/run-oracle.sh
```

The password is supplied explicitly, not hardcoded. The parameterless
Open reads those environment variables; the concrete Open also accepts
host, user, password, service and port (1521 by default). The same three
examples and shared conformance tests are selected at compile time. The
runner additionally exercises the OCI-specific lifecycle, native types,
long/empty LOBs and positional-marker scanner in both assertion modes
(the standalone C scanner runs once before the Ada builds).

Use CLOB rather than VARCHAR2 when empty text must be distinct from NULL.
Oracle's VARCHAR2 cannot store that distinction. Text comparisons in the
Oracle string test use DBMS_LOB.COMPARE. See DATABASE_DESIGN.md and the backend
specification for type mappings, supported statements and compatibility
limits.



### Native (Ada-only SQL engine)

The Native backend needs GNAT and GPRbuild only. No C library, database
server, connection configuration or file is needed.

```sh
./build-native.sh
./tests/database/run-native.sh
./bin/database/native/db_crud
```

All existing SQL examples and shared conformance tests run unchanged.
Native implements six SQL statements, typed parameters and values, SQL NULL,
simple constraints, sorting, DISTINCT, COUNT(*) and real transactions.
Parameterless Open creates an isolated, temporary in-memory database.
The concrete Native backend also accepts a filename, keeping the entire
database in RAM and writing a complete snapshot at explicit Commit or Close:

```ada
-- Using a fresh file for the example:
DB.Open ("people.db");
DB.Execute ("CREATE TABLE Person (Id INTEGER PRIMARY KEY)");
DB.Execute ("INSERT INTO Person VALUES (1)");
DB.Close; -- Save pending standalone changes.

DB.Open ("people.db"); -- Load existing tables and rows.
DB.Close;
```

File mode intentionally does not write on each Execute. Use Begin_Transaction
and Commit for an explicit save boundary before Close. Close discards an
uncommitted transaction, preserving earlier standalone changes. Finalization
releases resources but does not save pending writes; call Commit or Close
explicitly and handle I/O errors. The file format uses Ada's native stream
attributes and assumes the same compatible compiler/runtime and platform;
it is not a portable interchange format. Only one owner per file is
supported, and the .tmp/.bak sidecar names are reserved. There is no
power-loss durability guarantee.
The grammar is based on ODBC Minimum SQL Grammar but is not yet a complete
implementation of that standard. See [NATIVE_SQL.md](NATIVE_SQL.md) for
coverage and limits.

### Mock (Ada only)

The mock backend needs GNAT and GPRbuild but no native database development
libraries or server. Build and run its own tests in both assertion modes:

```sh
./build-mock.sh
./tests/database/run-mock.sh
```

The mock test executable is `bin/database/mock/test_mock`. The real SQL examples and
conformance tests are intentionally not built for Mock: it neither interprets
SQL nor stores actual database tables. Configure precise expectations, bind
values and provide scripted rows before calling application code.

```ada
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.Database.Backend; use NAT.Database.Backend;
with NAT.Database.Backend.Mock; use NAT.Database.Backend.Mock;

procedure Example is
   DB : Mock_Type;
begin
   DB.Expect ("SELECT name", Columns => (1 => To_Unbounded_String ("name")));
   DB.Add_Row ((1 => To_Value ("Ada")));
   DB.Open;
   declare
      S : Statement_Type'Class := DB.Prepare ("SELECT name");
   begin
      S.Execute;
      if not S.Next or else Text_Type'(S.Get (1)) /= "Ada" then
         raise Program_Error with "Unexpected mock row";
      end if;
   end;
   DB.Close;
   DB.Verify;
end Example;
```

`Expect` scripts preparations in FIFO order, including connection-level
`Execute`. `Add_Row` appends to the last queued script. The typed mock-only
`To_Value` constructors and `Null_Value` are fixture helpers; they do not
change the common NAT.Database Set/Get interface. `Fail_Next` injects one-shot
failures, and `Verify` rejects unfulfilled expectations and unconsumed faults.

## Bulk data test

The optional common `tests/database/test_bulk.adb` stress test runs on SQLite, MySQL,
Oracle and Native (RAM mode), not Mock. It is built with the normal project
but kept separate from the quick regression runners. Run it in both assertion
modes with:

```sh
./tests/database/run-bulk.sh sqlite
./tests/database/run-bulk.sh native
./tests/database/run-bulk.sh mysql
./tests/database/run-bulk.sh oracle
```

MySQL and Oracle require the same disposable database and environment settings
as their regular test runners, including Oracle's explicit password. The test
creates and removes its own `nat_database_bulk` table; an existing table with that
name is an error, not overwritten. Use a disposable schema and do not run
concurrent bulk tests against the same schema.

The default workload inserts 10,000 rows using a reused prepared statement,
reads and verifies all their values, updates 5,000 rows, deletes 2,500 rows,
checks the remaining 7,500 rows and rolls back an update of 1,000 rows.
It verifies the complete ordered result, values and counts after each write
and checks both the temporary and restored state for rollback. Checks remain
active with assertions disabled. Wall-clock elapsed times are reported using
`Ada.Real_Time`, including prepared statement lifecycle, bindings and commits
for write phases, and row iteration and value verification for read phases.
The rollback phase includes its update and verification before rollback.
The timings are diagnostic, not pass/fail performance thresholds or comparable
storage benchmarks (Native and default SQLite are RAM-only; server settings
and client round trips vary). Native now uses scoped container references
and validates INSERT before appending. UPDATE and DELETE stage only the
target row vector. Primary-key lookup is still linear, so a sequence of
inserts with a primary key may take considerably longer at larger row counts.

An optional row count of at least 20 scales the same workload:

```sh
./tests/database/run-bulk.sh native 1000
./tests/database/run-bulk.sh sqlite 100000
```

## Example

```ada
with Ada.Text_IO; use Ada.Text_IO;
with NAT.Database.Backend; use NAT.Database.Backend;
with NAT.Database.Backend.Selected;

procedure Example is
   DB : Selected.Database_Type;
begin
   DB.Open;
   DB.Execute ("CREATE TABLE nat_database_hello (message VARCHAR(100))");
   DB.Execute ("INSERT INTO nat_database_hello (message) VALUES ('Hello NAT.Database!')");

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("SELECT message FROM nat_database_hello");
   begin
      Stmt.Execute;

      while Stmt.Next loop
         Put_Line (Text_Type'(Stmt.Get (1)));
      end loop;
   end; -- Automatic statement finalization.

   DB.Execute ("DROP TABLE nat_database_hello");
   DB.Close;
end Example;
```

## Structure

```text
src/database/public/          Root package
src/database/backend/         Database-independent interface (spec only)
src/database/backend/sqlite/  Native SQLite driver and selected-package renaming
src/database/backend/mysql/   Native MySQL driver, C ABI adapter and selected renaming
src/database/backend/oracle/  Native Oracle OCI driver, adapter and selected renaming
src/database/backend/mock/    Pure Ada scripted test double
src/database/backend/native/  Pure Ada relational SQL engine
examples/database/   Hello, CRUD and transactions
tests/database/      Shared database, string and Ada type tests; test scripts
tests/database/sqlite/        SQLite-specific regression tests
tests/database/mysql/         MySQL-specific regression tests and type schema
tests/database/oracle/        Oracle-specific regression tests and schema fixtures
tests/database/mock/          Ada-only type, expectation, fault and lifecycle tests
tests/database/native/        Native SQL, transaction and lifetime regression tests
nat_database.gpr            GPR project
build-sqlite.sh      SQLite build
build-mysql.sh       MySQL build
build-oracle.sh      Oracle build
build-mock.sh        Mock build
build-native.sh      Native build
```

Statements use Ada limited class-wide return objects (build-in-place); no
statement access types or manual disposal are required.

See [DATABASE_DESIGN.md](DATABASE_DESIGN.md) for execution, ownership and type
contracts. The shared string and type tests exercise UTF-8 round trips, empty
values versus NULL, owned bindings, SQL-like input, numeric values,
UTC timestamps, binary values and all typed Set/Get overloads. Driver-specific
test schema fixtures keep this test logic portable; Oracle uses CLOB comparisons.
