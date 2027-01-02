with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Payment is
   function Get_Id (Item : Payment_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Payment_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Payment_Record_Type) is
   begin
      Bind (DB, 1, Item.Lease_Id);
      Bind (DB, 2, Item.Date);
      Bind (DB, 3, Item.Amount);
      Bind (DB, 4, Item.Reference);
      Bind (DB, 5, Item.Info);
      Bind (DB, 6, Item.Bank_Transaction_Id, Null_If_Unassigned => True);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Payment_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Lease_Id => Read_Id (DB, 2),
              Date => Read_Time (DB, 3),
              Amount => Read_Amount (DB, 4),
              Reference => Read_Text (DB, 5),
              Info => Read_Text (DB, 6),
              Bank_Transaction_Id => Read_Optional_Id (DB, 7));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Payment_Record_Type,
      Vectors     => Payment_Vectors,
      Table_Name  => "payments",
      Columns     => "lease_id, date, amount, reference, info, bank_transaction_id",
      Entity_Name => "Payment",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Payment_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Payment_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   procedure Insert_Assignments (Items : Payment_Vectors.Vector; Inserted, Skipped : out Natural)
     renames Storage.Insert_Batch;
   procedure Delete_Batch (Items : Payment_Vectors.Vector)
     renames Storage.Delete_Batch;
   procedure Unlink_Bank_Transaction (Id : Id_Type) is
      Stmt : Statement_Type'Class := Connection.all.Prepare
        ("UPDATE payments SET bank_transaction_id = NULL WHERE bank_transaction_id = ?");
   begin
      Bind (Stmt, 1, Id);
      Stmt.Execute;
      if Stmt.Next or else Stmt.Affected_Rows > 1 then
         raise Data_Error with "Unexpected payment unlink result";
      end if;
   end Unlink_Bank_Transaction;
   function Get_List return Payment_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Payment;
