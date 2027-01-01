with NAT.Database.Backend.Native.Values;

package body NAT.Database.Backend.Native.Storage is
   function Find_Table (Tables : Table_Vectors.Vector; Name : Unbounded_String)
      return Natural is
   begin
      for J in Tables.First_Index .. Tables.Last_Index loop
         declare
            T : constant Table_Vectors.Constant_Reference_Type :=
              Tables.Constant_Reference (J);
         begin
            if T.Name = Name then
               return J;
            end if;
         end;
      end loop;
      return 0;
   end Find_Table;

   function Find_Column (Table : Table_Type; Name : Unbounded_String)
      return Positive is
   begin
      for J in Table.Columns.First_Index .. Table.Columns.Last_Index loop
         declare
            C : constant Column_Vectors.Constant_Reference_Type :=
              Table.Columns.Constant_Reference (J);
         begin
            if C.Name = Name then
               return J;
            end if;
         end;
      end loop;
      raise Statement_Error with "Unknown column: " & To_String (Name);
   end Find_Column;

   procedure Create (Tables : in out Table_Vectors.Vector; Cmd : Command_Type) is
      Table : Table_Type;
      Primary_Keys : Natural := 0;
   begin
      if Find_Table (Tables, Cmd.Table_Name) /= 0 then
         raise Statement_Error with "Table already exists: " & To_String (Cmd.Table_Name);
      end if;
      Table.Name := Cmd.Table_Name;
      Table.Columns := Cmd.Columns;
      for J in Table.Columns.First_Index .. Table.Columns.Last_Index loop
         declare
            C : constant Column_Type := Table.Columns.Element (J);
         begin
            for K in Table.Columns.First_Index .. J - 1 loop
               if Table.Columns.Element (K).Name = C.Name then
                  raise Statement_Error with "Duplicate column: " & To_String (C.Name);
               end if;
            end loop;
            if C.Primary_Key then
               Primary_Keys := Primary_Keys + 1;
            end if;
         end;
      end loop;
      if Primary_Keys > 1 then
         raise Statement_Error with "Only one inline PRIMARY KEY is supported";
      end if;
      Tables.Append (Table);
   end Create;

   function Checked_Value (Column : Column_Type; Item : Value_Type) return Value_Type is
      V : constant Value_Type := Values.Coerce (Item, Column.Kind);
   begin
      if V.Kind = Null_Kind then
         if Column.Required then
            raise Statement_Error with "NULL in required column: " & To_String (Column.Name);
         end if;
      elsif V.Kind = Text_Kind and then Column.Max_Bytes /= 0
        and then Length (V.T) > Column.Max_Bytes
      then
         raise Statement_Error with "Character value exceeds column length: " & To_String (Column.Name);
      end if;
      return V;
   end Checked_Value;

   function Primary_Key (Columns : Column_Vectors.Vector) return Natural is
   begin
      for J in Columns.First_Index .. Columns.Last_Index loop
         if Columns.Constant_Reference (J).Primary_Key then
            return J;
         end if;
      end loop;
      return 0;
   end Primary_Key;

   procedure Validate_Required (Columns : Column_Vectors.Vector; Row : Row_Type) is
   begin
      for K in Columns.First_Index .. Columns.Last_Index loop
         if Columns.Constant_Reference (K).Required
           and then Row.Constant_Reference (K).Kind = Null_Kind
         then
            raise Statement_Error with "NULL in required column";
         end if;
      end loop;
   end Validate_Required;

   procedure Add_Key
     (Keys : in out Key_Sets.Set; Value : Value_Type;
      Position : out Key_Sets.Cursor) is
      Inserted : Boolean;
   begin
      Keys.Insert (Value, Position, Inserted);
      if not Inserted then
         raise Statement_Error with "Duplicate primary key";
      end if;
   end Add_Key;

   procedure Append_Row (Table : in out Table_Type; Row : Row_Type) is
      Key : constant Natural := Primary_Key (Table.Columns);
      Position : Key_Sets.Cursor;
   begin
      Validate_Required (Table.Columns, Row);
      if Key = 0 then
         Table.Rows.Append (Row);
      else
         Add_Key (Table.Keys, Row.Constant_Reference (Key), Position);
         begin
            Table.Rows.Append (Row);
         exception
            when others =>
               Table.Keys.Delete (Position);
               raise;
         end;
      end if;
   end Append_Row;

   function Build_Keys
     (Columns : Column_Vectors.Vector; Rows : Row_Vectors.Vector)
      return Key_Sets.Set is
      Key : constant Natural := Primary_Key (Columns);
      Position : Key_Sets.Cursor;
   begin
      return Result : Key_Sets.Set do
         for J in Rows.First_Index .. Rows.Last_Index loop
            declare
               Row : constant Row_Vectors.Constant_Reference_Type :=
                 Rows.Constant_Reference (J);
            begin
               Validate_Required (Columns, Row);
               if Key /= 0 then
                  Add_Key (Result, Row.Constant_Reference (Key), Position);
               end if;
            end;
         end loop;
      end return;
   end Build_Keys;
end NAT.Database.Backend.Native.Storage;
