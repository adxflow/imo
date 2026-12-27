with IMO.Model.Types; use IMO.Model.Types;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body IMO.Backend.SQL_Storage is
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

   -- Caller owns the current write transaction. Updating the one sequence row
   -- acquires a write lock, so no successful insert can publish a duplicate ID.
   function Next_Id (DB : in out Connection_Type'Class) return Id_Type is
      Result : Id_Type;
   begin
      DB.Execute ("UPDATE imo_identity SET last_id = last_id + 1 " &
                  "WHERE singleton = 1 AND last_id < 9223372036854775807");
      if DB.Changes /= 1 then raise Data_Error with "IMO identity sequence exhausted or missing"; end if;
      DB.Prepare ("SELECT last_id FROM imo_identity WHERE singleton = 1");
      if DB.Step /= Row then raise Data_Error with "IMO identity sequence missing"; end if;
      Result := Id_Type (DB.Get_Integer (0));
      if Result = No_Id or else DB.Step /= Done then
         raise Data_Error with "Invalid IMO identity sequence";
      end if;
      DB.Release;
      return Result;
   end Next_Id;

   procedure Finish_Write (DB : in out Connection_Type'Class; Inserting : Boolean) is
      Matched : Natural;
   begin
      if DB.Step /= Done then raise Data_Error with "Unexpected SQL write result"; end if;
      Matched := DB.Changes;
      DB.Release;
      if Matched = 0 and not Inserting then
         raise Not_Found with Entity_Name & " not found";
      elsif Matched /= 1 then
         raise Data_Error with "Unexpected SQL write count for " & Entity_Name;
      end if;
   end Finish_Write;

   procedure Save (DB : in out Connection_Type'Class; Item : in out Record_Type) is
      Saved : Record_Type := Item;
      Inserting : constant Boolean := Get_Id (Item) = No_Id;
   begin
      DB.Begin_Write;
      begin
         if Inserting then
            Set_Id (Saved, Next_Id (DB));
            DB.Prepare (Insert_SQL);
         else
            DB.Prepare (Update_SQL);
         end if;
         Bind_Record (DB, Saved);
         DB.Bind_Integer (Count + 1, Long_Long_Integer (Get_Id (Saved)));
         Finish_Write (DB, Inserting);
         DB.Commit_Write;
      exception
         when others =>
            DB.Release;
            DB.Rollback_Write;
            raise;
      end;
      -- A failed transaction never assigns an identity to the public object.
      if Inserting then Set_Id (Item, Get_Id (Saved)); end if;
   end Save;

   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Record_Type is
      Result : Record_Type;
   begin
      DB.Prepare (Select_SQL & " WHERE id = ?");
      DB.Bind_Integer (1, Long_Long_Integer (Id));
      if DB.Step /= Row then raise Not_Found with Entity_Name & " not found"; end if;
      Result := Read_Record (DB);
      DB.Release;
      return Result;
   exception
      when others =>
         DB.Release;
         raise;
   end Get;

   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) is
   begin
      DB.Begin_Write;
      begin
         DB.Prepare (Delete_SQL);
         DB.Bind_Integer (1, Long_Long_Integer (Id));
         Finish_Write (DB, Inserting => False);
         DB.Commit_Write;
      exception
         when others =>
            DB.Release;
            DB.Rollback_Write;
            raise;
      end;
   end Delete;

   function Get_List (DB : in out Connection_Type'Class) return Vectors.Vector is
      Result : Vectors.Vector;
   begin
      DB.Prepare (Select_SQL & " ORDER BY id");
      while DB.Step = Row loop
         Result.Append (Read_Record (DB));
      end loop;
      DB.Release;
      return Result;
   exception
      when others =>
         DB.Release;
         raise;
   end Get_List;
end IMO.Backend.SQL_Storage;
