with Ada.Text_IO; use Ada.Text_IO;
with NAT.Database.Backend; use NAT.Database.Backend;
with NAT.Database.Backend.Selected;

procedure db_transactions is
   DB : Selected.Database_Type;
begin
   DB.Open;
   DB.Execute ("CREATE TABLE nat_database_ledger (entry_text VARCHAR(100))");

   DB.Begin_Transaction;
   begin
      DB.Execute ("INSERT INTO nat_database_ledger (entry_text) VALUES ('committed')");
      DB.Commit;
   exception
      when others =>
         DB.Rollback;
         raise;
   end;

   DB.Begin_Transaction;
   begin
      DB.Execute ("INSERT INTO nat_database_ledger (entry_text) VALUES ('rolled back')");
      DB.Rollback;
   exception
      when others =>
         DB.Rollback;
         raise;
   end;

   declare
      Stmt : Statement_Type'Class :=
        DB.Prepare ("SELECT entry_text FROM nat_database_ledger");
   begin
      Stmt.Execute;
      while Stmt.Next loop
         Put_Line (Text_Type'(Stmt.Get (1)));
      end loop;
   end;

   DB.Execute ("DROP TABLE nat_database_ledger");
   DB.Close;
end db_transactions;
