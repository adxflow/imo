with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Streams;
with Ada.Text_IO; use Ada.Text_IO;
with NAT.Database.Backend; use NAT.Database.Backend;
with NAT.Database.Backend.SQLite;

procedure Test_Types is
   use type Ada.Calendar.Time;
   use type Ada.Streams.Stream_Element_Array;
   DB : SQLite.SQLite_Type;
   Stamp : constant Time_Type :=
     Ada.Calendar.Formatting.Time_Of (2026, 12, 28, 12, 34, 56, 0.123456789, Time_Zone => 0);
   Blob : constant Binary_Type := (0, 42, 255);
   Empty_Blob : constant Binary_Type (1 .. 0) := (others => 0);
   Text : constant Text_Type := "Gr" & Character'Val (195) & Character'Val (188)
     & Character'Val (195) & Character'Val (159) & "e" & ASCII.NUL & "!";
   procedure Check (OK : Boolean; Message : String) is
   begin
      if not OK then raise Program_Error with Message; end if;
   end Check;
begin
   DB.Open;
   DB.Execute ("CREATE TABLE types (i INTEGER, r REAL, b INTEGER, "
               & "t TEXT, ts TEXT, bin BLOB, n TEXT, empty_text TEXT, empty_blob BLOB)");
   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("INSERT INTO types VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)");
   begin
      Stmt.Set (1, Integer_Type'First);
      Stmt.Set (2, Float_Type'(1.25));
      Stmt.Set (3, Boolean_Type'(True));
      Stmt.Set (4, Text);
      Stmt.Set (5, Stamp);
      Stmt.Set (6, Blob);
      Stmt.Set_Null (7);
      Stmt.Set (8, "");
      Stmt.Set (9, Empty_Blob);
      Stmt.Execute;
   end;

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("SELECT * FROM types");
   begin
      Stmt.Execute;
      Check (Stmt.Next, "row");
      Check (Integer_Type'(Stmt.Get (1)) = Integer_Type'First, "integer");
      Check (Float_Type'(Stmt.Get (2)) = 1.25, "real");
      Check (Boolean_Type'(Stmt.Get (3)), "boolean");
      Check (Text_Type'(Stmt.Get (4)) = Text, "UTF-8/NUL");
      Check (Time_Type'(Stmt.Get (5)) = Stamp, "timestamp precision");
      Check (Binary_Type'(Stmt.Get (6)) = Blob, "binary");
      Check (Stmt.Is_Null (7), "null");
      Check (not Stmt.Is_Null (8) and then Text_Type'(Stmt.Get (8)) = "", "empty text");
      Check (not Stmt.Is_Null (9) and then Binary_Type'(Stmt.Get (9)) = Empty_Blob,
             "empty blob");
      declare
         V : Integer_Type;
         pragma Unreferenced (V);
      begin
         V := Stmt.Get (7);
         raise Program_Error with "NULL Get must fail";
      exception
         when Statement_Error => null;
      end;
   end;

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("SELECT 1.5, '1.000000001'");
   begin
      Stmt.Execute;
      Check (Stmt.Next, "Numeric and text row");
      Check (Float_Type'(Stmt.Get (1)) = 1.5, "Float retrieval");
      Check (Text_Type'(Stmt.Get (2)) = "1.000000001", "Exact numeric text");
      begin
         Check (Float_Type'(Stmt.Get (2)) = 0.0, "Text converted to float");
         raise Program_Error with "Text converted to float";
      exception
         when Statement_Error => null;
      end;
   end;
   -- SQLite text is length-based: NUL is data, not a C-string terminator.
   -- Keep this regression SQLite-specific because some other engines reject
   -- embedded NUL in text entirely.
   declare
      Stmt : Statement_Type'Class := DB.Prepare ("SELECT ?");

      procedure Check_NUL (Value : String) is
      begin
         Stmt.Set (1, Value);
         Stmt.Execute;
         Check (Stmt.Next, "NUL row");
         Check (not Stmt.Is_Null (1), "NUL byte is not SQL NULL");
         Check (Text_Type'(Stmt.Get (1)) = Value, "NUL text bytes");
         Check (not Stmt.Next, "NUL result end");
         Stmt.Reset;
      end Check_NUL;
   begin
      Check_NUL (String'(1 => ASCII.NUL));
      Check_NUL (ASCII.NUL & "leading");
      Check_NUL ("trailing" & ASCII.NUL);
      Check_NUL ("a" & ASCII.NUL & ASCII.NUL & "b" & ASCII.NUL);
   end;
   DB.Close;
   Put_Line ("SQLite type round-trip tests passed");
end Test_Types;
