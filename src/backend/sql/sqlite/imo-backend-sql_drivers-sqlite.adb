with Interfaces;
with Interfaces.C;
with Interfaces.C.Strings;
with System.Storage_Elements;

package body IMO.Backend.SQL_Drivers.SQLite is
   package C renames Interfaces.C;
   package CS renames Interfaces.C.Strings;
   package SSE renames System.Storage_Elements;
   use type C.int;
   use type CS.chars_ptr;
   use type System.Address;

   OK : constant C.int := 0;
   SQLite_Row : constant C.int := 100;
   SQLite_Done : constant C.int := 101;
   SQLite_Integer : constant C.int := 1;
   SQLite_Text : constant C.int := 3;
   -- SQLITE_TRANSIENT: SQLite copies the buffer before Bind_Text returns.
   Transient : constant System.Address := SSE.To_Address (SSE.Integer_Address'Last);

   function Native_Open (Filename : System.Address; DB : access System.Address;
                         Flags : C.int; VFS : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_open_v2";
   function Native_Close (DB : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_close";
   function Native_Error (DB : System.Address) return CS.chars_ptr
     with Import, Convention => C, External_Name => "sqlite3_errmsg";
   function Native_Busy_Timeout (DB : System.Address; Milliseconds : C.int) return C.int
     with Import, Convention => C, External_Name => "sqlite3_busy_timeout";
   function Native_Exec (DB, Command, Callback, Arg, Error : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_exec";
   function Native_Prepare (DB, Command : System.Address; Length : C.int;
                            Stmt : access System.Address; Tail : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_prepare_v2";
   function Native_Finalize (Stmt : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_finalize";
   function Native_Bind_Integer (Stmt : System.Address; Index : C.int;
                                 Value : Interfaces.Integer_64) return C.int
     with Import, Convention => C, External_Name => "sqlite3_bind_int64";
   function Native_Bind_Text (Stmt : System.Address; Index : C.int;
                              Value : System.Address; Length : C.int;
                              Destructor : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_bind_text";
   function Native_Step (Stmt : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_step";
   function Native_Column_Count (Stmt : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_column_count";
   function Native_Column_Type (Stmt : System.Address; Column : C.int) return C.int
     with Import, Convention => C, External_Name => "sqlite3_column_type";
   function Native_Column_Integer (Stmt : System.Address; Column : C.int)
                                  return Interfaces.Integer_64
     with Import, Convention => C, External_Name => "sqlite3_column_int64";
   function Native_Column_Text (Stmt : System.Address; Column : C.int) return System.Address
     with Import, Convention => C, External_Name => "sqlite3_column_text";
   function Native_Column_Bytes (Stmt : System.Address; Column : C.int) return C.int
     with Import, Convention => C, External_Name => "sqlite3_column_bytes";
   function Native_Changes (DB : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_changes";
   function Native_Autocommit (DB : System.Address) return C.int
     with Import, Convention => C, External_Name => "sqlite3_get_autocommit";
   function Copy_Bytes (Destination, Source : System.Address; Length : C.size_t)
                        return System.Address
     with Import, Convention => C, External_Name => "memcpy";

   procedure Check (DB : SQLite_Type; Code : C.int; Operation : String) is
   begin
      if Code = OK then return; end if;
      if DB.Handle /= System.Null_Address then
         declare
            Message : constant CS.chars_ptr := Native_Error (DB.Handle);
         begin
            if Message /= CS.Null_Ptr then
               raise Data_Error with "SQLite " & Operation & ": " & CS.Value (Message);
            end if;
         end;
      end if;
      raise Data_Error with "SQLite " & Operation & ":" & C.int'Image (Code);
   end Check;

   overriding function Is_Open (DB : SQLite_Type) return Boolean is
     (DB.Handle /= System.Null_Address);

   procedure Require_Idle (DB : SQLite_Type) is
   begin
      if not DB.Is_Open or else DB.Stmt /= System.Null_Address then
         raise State_Error with "SQLite connection is closed or has an active statement";
      end if;
   end Require_Idle;

   procedure Require_Statement (DB : SQLite_Type) is
   begin
      if not DB.Is_Open or else DB.Stmt = System.Null_Address then
         raise State_Error with "SQLite statement is not prepared";
      end if;
   end Require_Statement;

   procedure Require_Column (DB : SQLite_Type; Column : Natural; Kind : C.int) is
   begin
      Require_Statement (DB);
      if not DB.At_Row or else Column >= Natural (Native_Column_Count (DB.Stmt)) then
         raise State_Error with "SQLite result column is not available";
      end if;
      if Native_Column_Type (DB.Stmt, C.int (Column)) /= Kind then
         raise Data_Error with "SQLite result has an unexpected column type";
      end if;
   end Require_Column;

   procedure Open (DB : in out SQLite_Type; Filename : String) is
      Buffer : aliased constant C.char_array := C.To_C (Filename);
      Handle : aliased System.Address := System.Null_Address;
      Code : C.int;
   begin
      if DB.Is_Open then raise State_Error with "SQLite connection is already open"; end if;
      if Filename = "" then raise Data_Error with "SQLite filename is empty"; end if;
      for Ch of Filename loop
         if Ch = Character'Val (0) then raise Data_Error with "Invalid SQLite filename"; end if;
      end loop;
      Code := Native_Open (Buffer'Address, Handle'Access, 6, System.Null_Address);
      DB.Handle := Handle;
      begin
         Check (DB, Code, "open");
         Check (DB, Native_Busy_Timeout (DB.Handle, 5000), "busy timeout");
         DB.Execute ("PRAGMA foreign_keys = ON");
         DB.Execute ("PRAGMA synchronous = FULL");
      exception
         when others =>
            DB.Close;
            raise;
      end;
   end Open;

   overriding procedure Close (DB : in out SQLite_Type) is
   begin
      if not DB.Is_Open then return; end if;
      DB.Release;
      DB.Rollback_Write;
      Check (DB, Native_Close (DB.Handle), "close");
      DB.Handle := System.Null_Address;
   end Close;

   overriding procedure Execute (DB : in out SQLite_Type; Command : String) is
      Buffer : aliased constant C.char_array := C.To_C (Command);
   begin
      Require_Idle (DB);
      Check (DB, Native_Exec (DB.Handle, Buffer'Address, System.Null_Address,
                             System.Null_Address, System.Null_Address), "execute");
   end Execute;

   overriding procedure Prepare (DB : in out SQLite_Type; Command : String) is
      Buffer : aliased constant C.char_array := C.To_C (Command);
      Stmt : aliased System.Address := System.Null_Address;
      Code : C.int;
   begin
      Require_Idle (DB);
      Code := Native_Prepare (DB.Handle, Buffer'Address, -1, Stmt'Access, System.Null_Address);
      DB.Stmt := Stmt;
      begin
         Check (DB, Code, "prepare");
         if DB.Stmt = System.Null_Address then
            raise Data_Error with "SQLite prepared an empty statement";
         end if;
      exception
         when others =>
            DB.Release;
            raise;
      end;
   end Prepare;

   overriding procedure Release (DB : in out SQLite_Type) is
      Ignored : C.int;
      pragma Unreferenced (Ignored);
   begin
      -- A finalize error repeats the last step error; Step already reported it.
      if DB.Stmt /= System.Null_Address then
         Ignored := Native_Finalize (DB.Stmt);
         DB.Stmt := System.Null_Address;
      end if;
      DB.At_Row := False;
   end Release;

   overriding procedure Bind_Integer
     (DB : in out SQLite_Type; Index : Positive; Value : Long_Long_Integer) is
   begin
      Require_Statement (DB);
      Check (DB, Native_Bind_Integer (DB.Stmt, C.int (Index),
                                      Interfaces.Integer_64 (Value)), "bind integer");
   end Bind_Integer;

   overriding procedure Bind_Text
     (DB : in out SQLite_Type; Index : Positive; Value : String) is
      Buffer : aliased constant C.char_array := C.To_C (Value);
   begin
      Require_Statement (DB);
      Check (DB, Native_Bind_Text (DB.Stmt, C.int (Index), Buffer'Address,
                                   C.int (Value'Length), Transient), "bind text");
   end Bind_Text;

   overriding function Step (DB : in out SQLite_Type) return Step_Result is
      Code : C.int;
   begin
      Require_Statement (DB);
      DB.At_Row := False;
      Code := Native_Step (DB.Stmt);
      case Code is
         when SQLite_Row =>
            DB.At_Row := True;
            return Row;
         when SQLite_Done => return Done;
         when others =>
            Check (DB, Code, "step");
            raise Data_Error with "Unexpected SQLite step result";
      end case;
   end Step;

   overriding function Get_Integer (DB : SQLite_Type; Column : Natural) return Long_Long_Integer is
   begin
      Require_Column (DB, Column, SQLite_Integer);
      return Long_Long_Integer (Native_Column_Integer (DB.Stmt, C.int (Column)));
   end Get_Integer;

   overriding function Get_Text (DB : SQLite_Type; Column : Natural) return String is
      Source : System.Address;
      Bytes : C.int;
   begin
      Require_Column (DB, Column, SQLite_Text);
      Source := Native_Column_Text (DB.Stmt, C.int (Column));
      if Source = System.Null_Address then raise Data_Error with "SQLite text unavailable"; end if;
      Bytes := Native_Column_Bytes (DB.Stmt, C.int (Column));
      if Bytes = 0 then return ""; end if;
      declare
         Value : aliased String (1 .. Natural (Bytes)) := (others => Character'Val (0));
         Ignored : constant System.Address := Copy_Bytes (Value'Address, Source, C.size_t (Bytes));
         pragma Unreferenced (Ignored);
      begin
         return Value;
      end;
   end Get_Text;

   overriding function Changes (DB : SQLite_Type) return Natural is
   begin
      if not DB.Is_Open then raise State_Error with "SQLite connection is closed"; end if;
      return Natural (Native_Changes (DB.Handle));
   end Changes;

   overriding procedure Begin_Write (DB : in out SQLite_Type) is
   begin
      Require_Idle (DB);
      if Native_Autocommit (DB.Handle) = 0 then
         raise State_Error with "Nested SQLite transactions are not supported";
      end if;
      DB.Execute ("BEGIN IMMEDIATE");
   end Begin_Write;

   overriding procedure Commit_Write (DB : in out SQLite_Type) is
   begin
      DB.Execute ("COMMIT");
   end Commit_Write;

   overriding procedure Rollback_Write (DB : in out SQLite_Type) is
   begin
      Require_Idle (DB);
      if Native_Autocommit (DB.Handle) = 0 then
         DB.Execute ("ROLLBACK");
      end if;
   end Rollback_Write;
end IMO.Backend.SQL_Drivers.SQLite;
