with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Bank_Account is
   function Get_Id (Item : Bank_Account_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Bank_Account_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Bank_Account_Record_Type) is
   begin
      Bind (DB, 1, Item.Name);
      Bind (DB, 2, Item.Bank_Name);
      Bind (DB, 3, Item.Account_Holder);
      Bind (DB, 4, Item.IBAN);
      Bind (DB, 5, Item.BIC);
      Bind (DB, 6, Item.Currency);
      Bind (DB, 7, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Bank_Account_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Name => Read_Text (DB, 2),
              Bank_Name => Read_Text (DB, 3),
              Account_Holder => Read_Text (DB, 4),
              IBAN => Read_Text (DB, 5),
              BIC => Read_Text (DB, 6),
              Currency => Read_Text (DB, 7),
              Info => Read_Text (DB, 8));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Bank_Account_Record_Type,
      Vectors     => Bank_Account_Vectors,
      Table_Name  => "bank_accounts",
      Columns     => "name, bank_name, account_holder, iban, bic, currency, info",
      Entity_Name => "Bank_Account",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Bank_Account_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Bank_Account_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   function Get_List return Bank_Account_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Bank_Account;
