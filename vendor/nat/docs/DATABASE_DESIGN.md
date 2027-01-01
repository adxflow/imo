# NAT.Database — Design

## Principles

- Ada 2012, limited interfaces and native Ada types.
- The backend contract lives in `src/database/backend/nat-database-backend.ads` (spec only).
- Concrete backends are self-contained: no shared implementation or utility
  packages between drivers. Each backend validates its own SQL input.
- Drivers adapt to NAT.Database, not the other way around. Native imports stay inside
  the concrete backend body; no C types in the common API.
- Connection and statement are independent objects. A connection can prepare
  multiple statements; do not share handles across tasks without synchronization.
- The abstract connection contract includes Open, Is_Open and Close. The
  parameterless Open uses the selected backend's default configuration; the
  concrete driver owns explicit opening parameters, since filename, host,
  authentication and connection properties vary. Open on an already-open
  connection raises Connection_Error and preserves the existing connection.
  Close is idempotent when already closed.
- Parameters and result columns are 1-based. Overloaded Set/Get use the native
  Ada types directly; SQL NULL is Set_Null/Is_Null, not an additional type.
- The six NAT.Database data types are Integer_Type, Float_Type, Text_Type,
  Time_Type, Binary_Type and Boolean_Type. Boolean_Type is a subtype of
  Standard.Boolean, so data Set/Get uses it without conversion.
  Status predicates (Is_Open, Next, Is_Null) retain plain Ada Boolean.
  Exact fixed-point representations are application-defined (for example
  text or scaled integers); the common interface does not convert them.
- No universal SQL dialect, schema generator or additional type enum.

## Compile-time backend selection

The `NAT_DATABASE_BACKEND` GPR scenario variable selects the concrete driver's source
directory, native regression tests and linker settings. Its object directory
is backend-specific.
Each backend directory provides a spec-only `NAT.Database.Backend.Selected` library
package renaming of its concrete native package. For example, the SQLite
selection renames `NAT.Database.Backend.SQLite`. The renaming makes the driver's
`Database_Type` and parameterless/default `Open` available under the same
names without a wrapper, registry, runtime backend identifier or factory.

Examples and shared conformance tests use `NAT.Database.Backend` and
`NAT.Database.Backend.Selected` for database operations. The shared type
and string tests use test-only `Test_Type_Schema` and `Test_String_Schema`
specs from the selected backend's test directory so native column mappings
and CLOB comparison syntax do not enter the common API. Drivers may offer additional connection
configuration; backend selection itself never depends on runtime configuration.
SQLite uses its default in-memory connection. MySQL's parameterless Open reads
`NAT_DATABASE_MYSQL_HOST`, `NAT_DATABASE_MYSQL_PORT`, `NAT_DATABASE_MYSQL_USER`,
`NAT_DATABASE_MYSQL_PASSWORD` and `NAT_DATABASE_MYSQL_DATABASE`. The test runner defaults
to the disposable `natdb` test schema and user `natdb` with a fixed local test password;
explicit settings override its defaults. The library also defaults to user and schema
`natdb`, with an empty password unless explicitly configured. Explicit Open overloads remain backend-specific. MySQL binaries use `bin/database/mysql/`; Oracle uses `bin/database/oracle/`; Mock binaries
use `bin/database/mock/`; Native uses `bin/database/native/`; SQLite uses `bin/database/sqlite/`.

The examples use a portable subset of SQL (basic CREATE/DROP TABLE,
INSERT/UPDATE/DELETE/SELECT, INTEGER, VARCHAR, and explicitly bound
positional `?` parameters). The portable placeholder contract uses `?`
outside quoted strings, identifiers and comments; future drivers with other
native placeholders must translate them as needed. This is not a full SQL
dialect translator. Native driver-specific SQL can still be used by callers.

## Statement lifecycle

Prepare returns `Statement_Type'Class` by value using Ada build-in-place.
The concrete driver constructs its limited, controlled statement directly in
the caller's result object using an extended return statement. No statement
access type, manual disposal or backend package body is needed. A concrete
driver must finalize native resources on normal scope exit, unwinding and
failed statement construction. Finalization must not raise.

Use a separate declaration/block for each prepared statement. A limited
statement cannot be reassigned; use Reset to execute the same SQL again.
Close releases native resources early and is idempotent. Scope exit after
Close is safe. The connection must outlive all its statements; end their
scopes (or explicitly close them) before closing the connection.
Connection_Access is non-owning unless a concrete backend documents another
ownership contract.

Prepare accepts one SQL command. Set all parameters, including explicit NULL,
before Execute. Set retains its own bound data; callers may modify or discard
source buffers immediately after Set returns. Execute starts the statement and completes statements with no
result rows; Next exposes the first and subsequent rows. Get and Is_Null are
valid only after Next returns True. Next returns False at end, including for
writes, and remains False until Reset. Reset clears bindings, result state
and affected-row counts; all parameters must be set again. Close is valid after errors; automatic finalization always applies. Get rejects NULL and incompatible types. Overloaded
numeric literals should be qualified where required by Ada overload rules.

Use Affected_Rows after completion for a single INSERT/UPDATE/DELETE; it
counts matched rows for UPDATE even if values are unchanged. Drain a result
set (including DML RETURNING) before relying on the count. Close is not a
transaction rollback; do not interleave writes within an unfinished
write-result cursor. SQLite's native behavior applies to an early close.

Transactions are connection-wide, non-nested. Commit or Rollback after
successful Begin_Transaction. Rollback is safe if a native error already
aborted a transaction. Closing a connection with an uncommitted transaction
rolls it back in SQLite. Connection methods reject closed handles.

## SQLite type mapping

| NAT.Database type | SQLite storage | Notes |
| --- | --- | --- |
| Integer_Type | INTEGER | signed 64-bit |
| Float_Type | REAL | native double precision, not exact decimals |
| Boolean_Type | INTEGER | only 0 and 1 |
| Text_Type | TEXT | UTF-8 bytes with explicit length, including NUL |
| Time_Type | TEXT | UTC ISO-like date/time with fractional seconds, Ada.Calendar range/precision |
| Binary_Type | BLOB | empty blob distinct from NULL |
| NULL | NULL | explicit Set_Null |

SQLite's NUMERIC or REAL affinity can convert numeric text to binary float.
Use TEXT affinity to preserve application-defined numeric strings. SQL
sorting/arithmetic on text may differ from numeric arithmetic.
Get(Float_Type) also permits integer storage. Date/time mapping intentionally
uses the single Ada.Calendar.Time type; no custom civil-date records.

SQLite starts transactions with BEGIN and uses foreign keys and a 5-second
busy timeout. The native close fails while prepared native statements remain.
Connection finalization uses sqlite3_close_v2 for safe deferred native
cleanup, but applications must still end their statement scopes before
connection scope exit.

SQLite accepts positional ? placeholders natively. Other drivers adapt
the agreed portable subset; SQL syntax and additional capabilities may still
vary by database.

## MySQL backend

The MySQL implementation uses the native client prepared-statement API
(`mysql_stmt_prepare`, `mysql_stmt_bind_param`, `mysql_stmt_execute`,
`mysql_stmt_bind_result`, `mysql_stmt_fetch`). There is no SQL string
substitution or manual escaping of bound values. The client library's
`MYSQL_BIND`/metadata layouts vary between Oracle MySQL and MariaDB;
`nat_database_mysql_native.c` compiles against the installed headers and exposes
opaque native handles through C imports in the concrete Ada body. Ada
retains the public interface, build-in-place lifetimes, state and type rules.

| NAT.Database type | Recommended MySQL column | Notes |
| --- | --- | --- |
| Integer_Type | BIGINT | signed; out-of-range unsigned results rejected |
| Float_Type | DOUBLE | native binary floating point |
| Boolean_Type | BOOLEAN / TINYINT | only 0 and 1 |
| Text_Type | VARCHAR / TEXT | utf8mb4, explicit lengths including NUL |
| Time_Type | VARCHAR(40) | UTC text preserves Ada fractional precision |
| Binary_Type | BLOB / LONGBLOB | exact bytes, empty distinct from NULL |
| NULL | NULL | explicit Set_Null |

Native DATETIME(6) and TIMESTAMP(6) can be read as UTC time and used for
representable values; those columns are limited to six fractional digits
and native date ranges. For full Ada.Calendar.Time precision use VARCHAR(40).
Native DECIMAL results are retrieved as Float_Type through the client
library's binary double conversion, which may round. Explicitly select a
character representation for exact numeric text.

The connection requests utf8mb4, UTC session time, strict SQL mode and
InnoDB as the default storage engine. The client is opened with
CLIENT_FOUND_ROWS so unchanged matched UPDATEs are counted. The schemas used
by examples/tests must themselves default to utf8mb4. MySQL DDL can cause
implicit commits; use the transaction methods for transaction control and
transactional tables. Explicit Close rejects outstanding statements;
automatic finalization defers the native close until outstanding statements
are released. Prepared results are buffered by the client so statements
on the same connection can be interleaved, with memory proportional to
result size. The common interface covers one result set per statement;
prepared multi-result procedures are outside this common interface.
The native adapter tracks whether an executed result set is present,
separately from prepared column metadata. Reset frees only such a result
set before calling mysql_stmt_reset and clearing the owned bind buffers.
This avoids Connector/C errors for non-query, prepared-only and repeatedly
reset statements, while preserving cleanup of buffered query results.
A raw Execute consumes and discards results; use Prepare/Set for untrusted
values. Raw multi-statement execution is not enabled. The adapter
uses client-default security configuration without explicit TLS options;
remote deployments need a separate transport security review.

## Oracle Database backend

The OCI driver targets Instant Client 19c or newer, using its installed
header and library. Ada retains the existing class-wide statement return,
state machine, overloaded Set/Get and automatic finalization.
`nat_database_oracle_native.c` owns OCI environment, service, statement and descriptor
handles, buffers and temporary LOBs. There is no public OCI type or registry.
The portable marker translator converts only unquoted `?` to unique
`:nat_p_N` names; it recognizes doubled quotes, line/block comments and
Oracle alternative quoting with single-byte delimiters. It rejects native
bind markers, unterminated quotes/comments and unquoted semicolons. Bind
values are never substituted into SQL. Statements use OCIStmtPrepare2,
OCIBindByPos, OCIStmtExecute, OCIDefineByPos2 and OCIStmtFetch2.

| NAT.Database type | Recommended Oracle column | OCI parameter binding |
| --- | --- | --- |
| Integer_Type | NUMBER(19,0) | SQLT_INT, signed 64-bit |
| Float_Type | BINARY_DOUBLE | SQLT_BDOUBLE |
| Text_Type | VARCHAR2 / CLOB | SQLT_CHR or SQLT_CLOB |
| Time_Type | TIMESTAMP(9) | SQLT_TIMESTAMP, native descriptor |
| Binary_Type | BLOB | SQLT_BLOB, temporary locator |
| Boolean_Type | NUMBER(1,0) | SQLT_INT, 0 or 1 |
| NULL | NULL | NULL indicator -1 |

The client environment uses AL32UTF8; the database should also use AL32UTF8.
Nonempty text up to 4000 bytes binds as SQLT_CHR with explicit length.
Empty or longer text binds as a temporary CLOB. **Use CLOB for any text
column requiring an empty value distinct from SQL NULL.** Oracle VARCHAR2
cannot represent empty text; assigning an empty CLOB to VARCHAR2 can still
produce NULL by native SQL conversion. The driver binds a non-NULL empty LOB,
does not substitute sentinel characters, and does not attempt to infer or
rewrite the destination schema. CLOB comparisons need native SQL such as
DBMS_LOB.COMPARE; the shared string test selects a matching test-only fixture.
BLOBs (even zero-byte values) bind as temporary native LOBs. The driver
copies inputs and reads complete current-row LOB contents into memory, not
a streaming public interface. Lengths are restricted by memory, OCI, the
column declaration and Ada array ranges.

NUMBER results with nonpositive/unspecified scale and integral values can
be read as Integer_Type if in range. Other NUMBER results are read as
Float_Type through OCINumberToReal; binary floating-point columns also
use native double. Float_Type retrieval may round. For exact numeric text,
explicitly select a character representation (for example TO_CHAR).
Values outside the requested native type's range are rejected.
TIMESTAMP(9) stores a UTC wall-clock value (not a time-zone-bearing value)
and uses a native descriptor with nanosecond precision; the session uses
UTC. Native DATE is read using a fixed session date format. TIMESTAMP WITH
TIME ZONE, NCLOB-specific semantics, Oracle LONG, user-defined types,
PL/SQL, OUT parameters, DML RETURNING and multiple result sets are outside
the common interface.

Native statement metadata is populated on Execute for SELECT and remains
available until Reset or Close. OCI fetches results one row at a time; each
live statement has its own cursor. Reset releases and recreates the native
statement, clearing all bindings and metadata. Explicit Close rejects live
statements. Connection finalization rolls back and defers native shutdown
until outstanding statements are released. SELECT, INSERT, UPDATE, DELETE,
MERGE and CREATE/ALTER/DROP are the supported SQL subset. Oracle starts
transactions on writes; standalone DML uses OCI_COMMIT_ON_SUCCESS, while
Begin_Transaction turns that off until Commit or Rollback. DDL in an
explicit transaction is rejected to avoid Oracle's implicit commit.
Do not use SQL transaction-control commands; use the Ada methods.
No explicit TLS/TCPS options are provided; use a local test server until
remote transport configuration has been reviewed.

Parameterless Open reads NAT_DATABASE_ORACLE_HOST, NAT_DATABASE_ORACLE_PORT,
NAT_DATABASE_ORACLE_USER, NAT_DATABASE_ORACLE_PASSWORD and NAT_DATABASE_ORACLE_SERVICE; defaults
are 127.0.0.1, 1521, nat_database, empty password and FREEPDB1 respectively.
The test runner requires a supplied disposable password. Oracle SQL and type
fixtures do not change the common interface.



## Mock backend

The Mock backend is a test double, not an in-memory SQL engine. It has no C
imports, external database library, server, SQL parser or table storage.
Script expectations in FIFO Prepare order with exact SQL and expected
parameter values; attach predefined result rows and column names with Add_Row.
Raw connection Execute uses a prepared statement and discards its result.
Every expectation must be executed (including an injected execution failure)
at least once. Reset clears bindings and replays the same script. Verify
rejects queued/unfulfilled expectations, live statements, open transactions
and unused one-shot faults. SQL comparisons are byte exact, not normalized.

Fixture values are private, typed mock-only helpers. Bindings and results
are copied into ordinary Ada standard-library containers; all six typed
Set/Get overloads and explicit NULL are implemented. Mock transactions only
track the abstract lifecycle; they do not implement database isolation or
rollback of data. Fail_Next injects Open, Prepare, Execute, Next, Begin,
Commit or Rollback failures. Connection Close rejects live statements.
A protected table of internal lifetime tokens shares only counters and
fault flags; it is not a backend-selection registry. Finalization invalidates
the owner and releases the token when the last statement is closed.
No unchecked access, statement allocation/disposal or unchecked deallocation
is needed. The connection must still outlive its statements in valid use.

The Mock own suite uses class-wide dispatch, exact scripted parameters and
results, all six typed Set/Get overloads, NULL/empty distinction, reset,
metadata, wrong SQL/parameters, one-shot faults and defensive lifetimes.
The real SQLite/MySQL conformance tests do not run against Mock because
their SQL requires a real engine. Do not treat scripted success as a
database integration test.

## Native backend

Native implements the same Connection_Type and Statement_Type interfaces,
without native imports or server configuration. It is not Mock: SQL is
actually parsed and executed on independent databases owned by Open/Close.

The concrete backend uses private discriminated Ada records for typed
values, including distinct unbound and NULL states. Private child packages
separate Lexer, Parser, Values, Storage, Executor and Persistence. Tables and
rows are standard Ada containers; the parse tree uses an arena of
condition nodes. Prepare owns a command, typed bindings and result rows.
Execution validates schema references and bindings; Reset clears bindings,
results and execution state. Results are materialized and remain valid
across later writes by other statements on the open connection.

A protected map owns connection state, addressed through stable IDs.
No statement or connection access value is required; explicit Close rejects
live statements, and finalization invalidates them safely. Scoped Ada
container references avoid copying entire tables during lookup, selection
and comparison. Each table with a primary key owns an Ada ordered set of
its typed key values; uniqueness uses the same comparison as SQL on that
column. INSERT constructs and validates its complete row, inserts its key
in O(log n) key comparisons and appends the row, removing the key if the
append fails. UPDATE modifies a candidate vector of the target table's rows
and builds a candidate index if the key changes. DELETE builds a candidate
of survivors and removes deleted keys from a staged copy of the index.
They publish by moving the candidates only after all checks succeed. UPDATE
does not revalidate unchanged primary keys. DDL continues to stage a complete
catalog. Begin takes a separate snapshot and saves the dirty flag;
Rollback restores both, including indexes and DDL. SELECT sorts row indices
and materializes owned result values, never returning references into live
tables. Nested transactions are rejected. Parameterless Open keeps
a private transient database. The concrete Open(Filename) overload adds
optional snapshot persistence without changing the common interface.

File mode is deliberately write-back: Execute modifies RAM, Commit saves
dirty tables before ending a transaction, and explicit Close saves dirty
standalone changes (the pre-transaction snapshot if a transaction is
still open). Rollback never writes. Failed save leaves the connection and
transaction available for retry or rollback. The protected map reserves
the connection during a save, but Persistence performs all file I/O
outside protected actions. File-mode Finalize releases the reservation
without implicitly saving unsynced changes or swallowing write failures.

Persistence uses Ada.Streams.Stream_IO and versioned native vector stream
attributes, including a header and end marker. Table streams still contain
only the name, columns and rows in their original order. The primary-key
index is rebuilt from the validated rows on load, not serialized. The
existing snapshot tags are retained for the six supported types. The retired fixed-point tag is
rejected on read; no automatic conversion or overwrite is performed. The
companion files Filename.tmp and Filename.bak are reserved. A complete temporary snapshot
is closed before moving the old file to its backup and publishing the new
file. Open recovers a valid backup when the primary is missing; invalid
primary input is rejected rather than silently replaced. No last valid
snapshot is intentionally truncated. This is a local trusted-file format
with no cross-runtime guarantee, no checksum, no synchronization against
other processes or aliased paths and no guarantee of power-loss durability.

The supported SQL subset and deliberate restrictions are in
[NATIVE_SQL.md](NATIVE_SQL.md). The common API is unchanged. The strategy
prioritizes correctness over performance; the internal primary-key index
enforces uniqueness but does not accelerate queries. There is no query
optimizer, and database copies make large workloads unsuitable for now.

## Verification

Run the module's test suites for each selected backend in both assertion modes.
Native database tests require disposable schemas and configured client libraries.
The shared string/type tests use backend-specific schema fixtures without
changing the common interface. Mock tests do not establish native SQL behavior.
See [DATABASE.md](DATABASE.md) for commands, connection settings and examples.
