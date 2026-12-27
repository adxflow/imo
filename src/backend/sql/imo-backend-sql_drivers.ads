package IMO.Backend.SQL_Drivers is
   type Connection_Type is limited interface;
   type Connection_Access is access all Connection_Type'Class;

   type Step_Result is (Row, Done);

   function Is_Open (DB : Connection_Type) return Boolean is abstract;
   procedure Close (DB : in out Connection_Type) is abstract;

   -- One active prepared statement per connection. Parameters are 1-based,
   -- result columns 0-based. Bind_Text accepts UTF-8 bytes (including NUL).
   procedure Execute (DB : in out Connection_Type; Command : String) is abstract;
   procedure Prepare (DB : in out Connection_Type; Command : String) is abstract;
   procedure Release (DB : in out Connection_Type) is abstract;
   procedure Bind_Integer
     (DB : in out Connection_Type; Index : Positive; Value : Long_Long_Integer) is abstract;
   procedure Bind_Text
     (DB : in out Connection_Type; Index : Positive; Value : String) is abstract;
   function Step (DB : in out Connection_Type) return Step_Result is abstract;
   function Get_Integer (DB : Connection_Type; Column : Natural) return Long_Long_Integer is abstract;
   function Get_Text (DB : Connection_Type; Column : Natural) return String is abstract;

   -- Matched rows for UPDATE, even when values are unchanged; inserted or
   -- deleted rows otherwise. Release must not raise for a valid connection.
   function Changes (DB : Connection_Type) return Natural is abstract;

   -- Standalone writes only. A successful Begin_Write requires Commit_Write
   -- or Rollback_Write; rollback is idempotent after automatic native aborts.
   procedure Begin_Write (DB : in out Connection_Type) is abstract;
   procedure Commit_Write (DB : in out Connection_Type) is abstract;
   procedure Rollback_Write (DB : in out Connection_Type) is abstract;
end IMO.Backend.SQL_Drivers;
