------------------------------------------------------------------------------
--  NAT.Database
--  Backend: MySQL
--
--  Native libraries:    MySQL C client (libmysqlclient) or
--                       MariaDB Connector/C (libmariadb)
--  C API target:        MySQL 8.x prepared-statement API
--  Binding:             C imports through nat_database_mysql_native.c
--  Client selection:    build-mysql.sh (pkg-config / client config utility)
--
--
--  NAT.Database data type mapping (recommended MySQL / MariaDB column types)
--
--  NAT.Database type           MySQL / MariaDB type
--  -------------------  ----------------------
--  Integer_Type         BIGINT (signed)
--  Float_Type           DOUBLE
--  Text_Type            VARCHAR / TEXT family (utf8mb4)
--  Time_Type            VARCHAR(40)
--  Binary_Type          BLOB / LONGBLOB
--  Boolean_Type         BOOLEAN / TINYINT (0 or 1)
--  NULL                 NULL (Set_Null / Is_Null)
--
--  Native DECIMAL results are read as Float_Type (potential rounding).
--  Time_Type      uses UTC text for full Ada.Calendar precision; native
--  DATETIME(6) / TIMESTAMP(6) support only representable values with up to
--  six fractional digits.
--  TEXT family: TINYTEXT, TEXT, MEDIUMTEXT and LONGTEXT.
--  Text uses explicit byte lengths, including embedded NUL.
--  Empty text and empty blobs are distinct from SQL NULL.
--
--  Native C parameter bindings (MYSQL_BIND.buffer_type)
--
--  NAT.Database type           MySQL binding         C value / representation
--  -------------------  --------------------  ------------------------
--  Integer_Type         MYSQL_TYPE_LONGLONG   int64_t
--  Float_Type           MYSQL_TYPE_DOUBLE     double
--  Text_Type            MYSQL_TYPE_STRING     UTF-8 bytes
--  Time_Type            MYSQL_TYPE_STRING     UTC date/time text
--  Binary_Type          MYSQL_TYPE_BLOB       Binary bytes
--  Boolean_Type         MYSQL_TYPE_LONGLONG   int64_t (0 or 1)
--  NULL                 MYSQL_TYPE_NULL       No value
--
--  Text and binary values are passed as const void * with an explicit
--  unsigned long byte length. The C adapter owns a copy of the value.
------------------------------------------------------------------------------

with Ada.Finalization;
with System;

package NAT.Database.Backend.MySQL is

   type MySQL_Type is new Ada.Finalization.Limited_Controlled
     and Connection_Type with private;

   -- Parameterless Open uses NAT_DATABASE_MYSQL_* environment variables.
   overriding procedure Open (DB : in out MySQL_Type);
   procedure Open
     (DB : in out MySQL_Type;
      Host, User, Password, Database : String;
      Port : Positive := 3306);

   overriding function Is_Open
     (DB : MySQL_Type) return Boolean;
   overriding procedure Close (DB : in out MySQL_Type);
   overriding procedure Execute (DB : in out MySQL_Type; SQL : String);
   overriding function Prepare
     (DB : in out MySQL_Type; SQL : String) return Statement_Type'Class;
   overriding procedure Begin_Transaction (DB : in out MySQL_Type);
   overriding procedure Commit (DB : in out MySQL_Type);
   overriding procedure Rollback (DB : in out MySQL_Type);

   -- Common concrete type name exposed by each selected backend.
   subtype Database_Type is MySQL_Type;

private

   type MySQL_Type is new Ada.Finalization.Limited_Controlled
     and Connection_Type with record
      Handle : System.Address := System.Null_Address;
      In_Transaction : Boolean := False;
   end record;

   overriding procedure Finalize (DB : in out MySQL_Type);

   type Statement_State is (Ready, Running, At_Row, Exhausted, Failed, Closed);

   type MySQL_Statement is new Ada.Finalization.Limited_Controlled
     and Statement_Type with record
      Handle    : System.Address := System.Null_Address;
      State     : Statement_State := Closed;
      Count     : Natural := 0;
   end record;

   overriding procedure Execute (Stmt : in out MySQL_Statement);
   overriding function Next (Stmt : in out MySQL_Statement) return Boolean;
   overriding procedure Reset (Stmt : in out MySQL_Statement);
   overriding procedure Close (Stmt : in out MySQL_Statement);
   overriding procedure Finalize (Stmt : in out MySQL_Statement);

   overriding procedure Set
     (Stmt : in out MySQL_Statement; Index : Parameter_Index; Value : Integer_Type);
   overriding procedure Set
     (Stmt : in out MySQL_Statement; Index : Parameter_Index; Value : Float_Type);
   overriding procedure Set
     (Stmt : in out MySQL_Statement; Index : Parameter_Index; Value : Boolean_Type);
   overriding procedure Set
     (Stmt : in out MySQL_Statement; Index : Parameter_Index; Value : Text_Type);
   overriding procedure Set
     (Stmt : in out MySQL_Statement; Index : Parameter_Index; Value : Time_Type);
   overriding procedure Set
     (Stmt : in out MySQL_Statement; Index : Parameter_Index; Value : Binary_Type);
   overriding procedure Set_Null
     (Stmt : in out MySQL_Statement; Index : Parameter_Index);

   overriding function Get
     (Stmt : MySQL_Statement; Column : Column_Index) return Integer_Type;
   overriding function Get
     (Stmt : MySQL_Statement; Column : Column_Index) return Float_Type;
   overriding function Get
     (Stmt : MySQL_Statement; Column : Column_Index) return Boolean_Type;
   overriding function Get
     (Stmt : MySQL_Statement; Column : Column_Index) return Text_Type;
   overriding function Get
     (Stmt : MySQL_Statement; Column : Column_Index) return Time_Type;
   overriding function Get
     (Stmt : MySQL_Statement; Column : Column_Index) return Binary_Type;
   overriding function Is_Null
     (Stmt : MySQL_Statement; Column : Column_Index) return Boolean;

   overriding function Column_Count (Stmt : MySQL_Statement) return Natural;
   overriding function Column_Name
     (Stmt : MySQL_Statement; Column : Column_Index) return String;
   overriding function Affected_Rows (Stmt : MySQL_Statement) return Natural;

end NAT.Database.Backend.MySQL;
