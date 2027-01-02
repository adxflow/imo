with IMO.Database.Storage;
with IMO.Database.Payment;
with IMO.Database.Invoice;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Bank_Transaction is
   function Get_Id (Item : Bank_Transaction_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Bank_Transaction_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Bank_Transaction_Record_Type) is
   begin
      Bind (DB, 1, Item.Bank_Account_Id);
      Bind (DB, 2, Item.Booking_Date);
      Bind (DB, 3, Item.Value_Date);
      Bind (DB, 4, Item.Booking_Text);
      Bind (DB, 5, Item.Purpose);
      Bind (DB, 6, Item.Creditor_Id);
      Bind (DB, 7, Item.Mandate_Reference);
      Bind (DB, 8, Item.End_To_End_Reference);
      Bind (DB, 9, Item.Counterparty_Name);
      Bind (DB, 10, Item.Counterparty_IBAN);
      Bind (DB, 11, Item.Counterparty_BIC);
      Bind (DB, 12, Item.Amount);
      Bind (DB, 13, Item.Currency);
      Bind (DB, 14, Item.Booked);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Bank_Transaction_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Bank_Account_Id => Read_Id (DB, 2),
              Booking_Date => Read_Time (DB, 3),
              Value_Date => Read_Time (DB, 4),
              Booking_Text => Read_Text (DB, 5),
              Purpose => Read_Text (DB, 6),
              Creditor_Id => Read_Text (DB, 7),
              Mandate_Reference => Read_Text (DB, 8),
              End_To_End_Reference => Read_Text (DB, 9),
              Counterparty_Name => Read_Text (DB, 10),
              Counterparty_IBAN => Read_Text (DB, 11),
              Counterparty_BIC => Read_Text (DB, 12),
              Amount => Read_Amount (DB, 13),
              Currency => Read_Text (DB, 14),
              Booked => Read_Boolean (DB, 15));
   end Read_Record;

   procedure Unlink (Id : Id_Type) is
   begin
      IMO.Database.Payment.Unlink_Bank_Transaction (Id);
      IMO.Database.Invoice.Unlink_Bank_Transaction (Id);
   end Unlink;

   package Storage is new IMO.Database.Storage
     (Record_Type => Bank_Transaction_Record_Type,
      Vectors     => Bank_Transaction_Vectors,
      Table_Name  => "bank_transactions",
      Columns     => "bank_account_id, booking_date, value_date, booking_text, purpose, creditor_id, mandate_reference, end_to_end_reference, counterparty_name, counterparty_iban, counterparty_bic, amount, currency, booked",
      Entity_Name => "Bank_Transaction",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record,
      Before_Batch_Delete => Unlink);

   procedure Save (Item : in out Bank_Transaction_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Bank_Transaction_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   procedure Delete_Batch (Items : Bank_Transaction_Vectors.Vector)
     renames Storage.Delete_Batch;
   procedure Import_Batch (Items : Bank_Transaction_Vectors.Vector; Inserted, Skipped : out Natural)
     renames Storage.Insert_Batch;
   function Get_List return Bank_Transaction_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Bank_Transaction;
