with Ada.Text_IO; use Ada.Text_IO;
with NAT.Database.Backend; use NAT.Database.Backend;
with NAT.Database.Backend.Selected;

procedure db_crud is
   DB : Selected.Database_Type;
   Id : Integer_Type;
begin
   DB.Open;
   DB.Execute ("CREATE TABLE nat_database_contacts "
               & "(id INTEGER PRIMARY KEY, name VARCHAR(100) NOT NULL)");

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("INSERT INTO nat_database_contacts (id, name) VALUES (?, ?)");
   begin
      Stmt.Set (1, Integer_Type'(1));
      Stmt.Set (2, "Ada Lovelace");
      Stmt.Execute;
   end;

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("UPDATE nat_database_contacts SET name = ? WHERE id = ?");
   begin
      Stmt.Set (1, "Ada");
      Stmt.Set (2, Integer_Type'(1));
      Stmt.Execute;
      Put_Line ("Updated:" & Natural'Image (Stmt.Affected_Rows));
   end;

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("SELECT id, name FROM nat_database_contacts ORDER BY id");
   begin
      Stmt.Execute;
      while Stmt.Next loop
         Id := Stmt.Get (1);
         Put_Line (Integer_Type'Image (Id) & " " & Text_Type'(Stmt.Get (2)));
      end loop;
   end;

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("DELETE FROM nat_database_contacts WHERE id = ?");
   begin
      Stmt.Set (1, Integer_Type'(1));
      Stmt.Execute;
   end;

   DB.Execute ("DROP TABLE nat_database_contacts");
   DB.Close;
end db_crud;
