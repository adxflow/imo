with IMO.Model.Types; use IMO.Model.Types;
with Ada.Strings.Fixed;
with Ada.Exceptions;
with NATDB.Backend;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body IMO.Database.Storage is
   -- All identifiers come from trusted compile-time entity mappings, never
   -- application text. Both SQLite and MySQL accept positional parameters.
   Count : constant Positive := 1 + Ada.Strings.Fixed.Count (Columns, ",");
   Parameters : constant String := Ada.Strings.Fixed."*" (Count, "?, ") & "?";

   function Assignments return String is
      Result : Unbounded_String;
   begin
      for Ch of Columns loop
         if Ch = ',' then
            Append (Result, " = ?,");
         else
            Append (Result, Ch);
         end if;
      end loop;
      Append (Result, " = ?");
      return To_String (Result);
   end Assignments;

   Insert_SQL : constant String :=
     "INSERT INTO " & Table_Name & " (" & Columns & ", id) VALUES (" & Parameters & ")";
   Update_SQL : constant String :=
     "UPDATE " & Table_Name & " SET " & Assignments & " WHERE id = ?";
   Select_SQL : constant String := "SELECT id, " & Columns & " FROM " & Table_Name;
   Delete_SQL : constant String := "DELETE FROM " & Table_Name & " WHERE id = ?";

   -- The caller owns a write transaction. The sequence row is updated
   -- before insertion and shared across all entity tables.
   function Next_Id (DB : in out NATDB.Backend.Connection_Type'Class) return Id_Type is
      Result : Id_Type;
   begin
      declare
         Stmt : Statement_Type'Class := DB.Prepare
           ("UPDATE imo_identity SET last_id = last_id + 1 " &
            "WHERE singleton = 1 AND last_id < 9223372036854775807");
      begin
         Stmt.Execute;
         if Stmt.Affected_Rows /= 1 then
            raise Data_Error with "IMO identity sequence exhausted or missing";
         end if;
      end;
      declare
         Stmt : Statement_Type'Class := DB.Prepare
           ("SELECT last_id FROM imo_identity WHERE singleton = 1");
      begin
         Stmt.Execute;
         if not Stmt.Next then
            raise Data_Error with "IMO identity sequence missing";
         end if;
         Result := Id_Type (NATDB.Backend.Integer_Type'(Stmt.Get (1)));
         if Result = No_Id or else Stmt.Next then
            raise Data_Error with "Invalid IMO identity sequence";
         end if;
      end;
      return Result;
   end Next_Id;

   procedure Finish_Write (Stmt : in out Statement_Type'Class; Inserting : Boolean) is
      Matched : Natural;
   begin
      Stmt.Execute;
      if Stmt.Next then
         raise Data_Error with "Unexpected SQL write result";
      end if;
      Matched := Stmt.Affected_Rows;
      if Matched = 0 and not Inserting then
         raise Not_Found with Entity_Name & " not found";
      elsif Matched /= 1 then
         raise Data_Error with "Unexpected SQL write count for " & Entity_Name;
      end if;
   end Finish_Write;

   procedure Save (Item : in out Record_Type) is
      DB : NATDB.Backend.Connection_Type'Class renames Connection.all;
      Saved : Record_Type := Item;
      Inserting : constant Boolean := Get_Id (Item) = No_Id;
   begin
      Begin_Write;
      begin
         if Inserting then
            Set_Id (Saved, Next_Id (DB));
         end if;
         declare
            Stmt : Statement_Type'Class :=
              DB.Prepare (if Inserting then Insert_SQL else Update_SQL);
         begin
            Bind_Record (Stmt, Saved);
            Stmt.Set (Count + 1, NATDB.Backend.Integer_Type (Get_Id (Saved)));
            Finish_Write (Stmt, Inserting);
         end;
         DB.Commit;
      exception
         when others =>
            DB.Rollback;
            raise;
      end;
      if Inserting then
         Set_Id (Item, Get_Id (Saved));
      end if;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Save;

   function Get (Id : Id_Type) return Record_Type is
      DB : NATDB.Backend.Connection_Type'Class renames Connection.all;
      Stmt : Statement_Type'Class := DB.Prepare (Select_SQL & " WHERE id = ?");
   begin
      Stmt.Set (1, NATDB.Backend.Integer_Type (Id));
      Stmt.Execute;
      if not Stmt.Next then
         raise Not_Found with Entity_Name & " not found";
      end if;
      return Read_Record (Stmt);
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Get;

   procedure Delete (Id : Id_Type) is
      DB : NATDB.Backend.Connection_Type'Class renames Connection.all;
   begin
      Begin_Write;
      begin
         declare
            Stmt : Statement_Type'Class := DB.Prepare (Delete_SQL);
         begin
            Stmt.Set (1, NATDB.Backend.Integer_Type (Id));
            Finish_Write (Stmt, Inserting => False);
         end;
         DB.Commit;
      exception
         when others =>
            DB.Rollback;
            raise;
      end;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Delete;

   function Get_List return Vectors.Vector is
      DB : NATDB.Backend.Connection_Type'Class renames Connection.all;
      Stmt : Statement_Type'Class := DB.Prepare (Select_SQL & " ORDER BY id");
      Result : Vectors.Vector;
   begin
      Stmt.Execute;
      while Stmt.Next loop
         Result.Append (Read_Record (Stmt));
      end loop;
      return Result;
   exception
      when E : NATDB.Backend.Database_Error | NATDB.Backend.Statement_Error =>
         raise Data_Error with Ada.Exceptions.Exception_Message (E);
      when E : NATDB.Backend.Connection_Error =>
         raise State_Error with Ada.Exceptions.Exception_Message (E);
   end Get_List;
end IMO.Database.Storage;
