with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Invoice is
   function Get_Id (Item : Invoice_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Invoice_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Invoice_Record_Type) is
   begin
      Bind (DB, 1, Item.Building_Id);
      Bind (DB, 2, Item.Number);
      Bind (DB, 3, Item.Date);
      Bind (DB, 4, Item.Due_Date);
      Bind (DB, 5, Item.Supplier);
      Bind (DB, 6, Item.Amount);
      Bind (DB, 7, Item.Info);
      Bind (DB, 8, Item.Allocatable);
      Bind (DB, 9, Item.Bank_Transaction_Id, Null_If_Unassigned => True);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Invoice_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Building_Id => Read_Id (DB, 2),
              Number => Read_Text (DB, 3),
              Date => Read_Time (DB, 4),
              Due_Date => Read_Time (DB, 5),
              Supplier => Read_Text (DB, 6),
              Amount => Read_Amount (DB, 7),
              Info => Read_Text (DB, 8),
              Allocatable => Read_Boolean (DB, 9),
              Bank_Transaction_Id => Read_Optional_Id (DB, 10));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Invoice_Record_Type,
      Vectors     => Invoice_Vectors,
      Table_Name  => "invoices",
      Columns     => "building_id, number, date, due_date, supplier, amount, info, allocatable, bank_transaction_id",
      Entity_Name => "Invoice",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Invoice_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Invoice_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   procedure Unlink_Bank_Transaction (Id : Id_Type) is
      Stmt : Statement_Type'Class := Connection.all.Prepare
        ("UPDATE invoices SET bank_transaction_id = NULL WHERE bank_transaction_id = ?");
   begin
      Bind (Stmt, 1, Id);
      Stmt.Execute;
      if Stmt.Next or else Stmt.Affected_Rows > 1 then
         raise Data_Error with "Unexpected invoice unlink result";
      end if;
   end Unlink_Bank_Transaction;
   function Get_List return Invoice_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Invoice;
