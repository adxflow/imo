with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Deposit is
   function Get_Id (Item : Deposit_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Deposit_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Deposit_Record_Type) is
   begin
      Bind (DB, 1, Item.Lease_Id);
      Bind (DB, 2, Item.Date);
      Bind (DB, 3, Item.Amount);
      Bind (DB, 4, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Deposit_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Lease_Id => Read_Id (DB, 2),
              Date => Read_Time (DB, 3),
              Amount => Read_Amount (DB, 4),
              Info => Read_Text (DB, 5));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Deposit_Record_Type,
      Vectors     => Deposit_Vectors,
      Table_Name  => "deposits",
      Columns     => "lease_id, entry_date, amount_centi, info",
      Entity_Name => "Deposit",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Deposit_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Deposit_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   function Get_List return Deposit_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Deposit;
