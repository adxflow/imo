with Ada.Text_IO; use Ada.Text_IO;
with NAT.Database.Backend; use NAT.Database.Backend;
with NAT.Database.Backend.Selected;

procedure db_hello is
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
   end;

   DB.Execute ("DROP TABLE nat_database_hello");
   DB.Close;
end db_hello;
