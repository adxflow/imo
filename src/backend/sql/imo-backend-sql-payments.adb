with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Payments is
   use SQL_Drivers;

   function Get_Id (Item : Payment_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Payment_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Payment_Record_Type) is
   begin
      Bind (DB, 1, Item.Lease_Id);
      Bind (DB, 2, Item.Date);
      Bind (DB, 3, Item.Amount);
      Bind (DB, 4, Item.Reference);
      Bind (DB, 5, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Payment_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Lease_Id => Read_Id (DB, 1),
              Date => Read_Time (DB, 2),
              Amount => Read_Amount (DB, 3),
              Reference => Read_Text (DB, 4),
              Info => Read_Text (DB, 5));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Payment_Record_Type,
      Vectors     => Payment_Vectors,
      Table_Name  => "payments",
      Columns     => "lease_id, entry_date, amount_centi, payment_reference, info",
      Entity_Name => "Payment",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Payment_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Payment_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Payment_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Payments;
