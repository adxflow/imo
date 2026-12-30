with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Rent is
   function Get_Id (Item : Rent_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Rent_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Rent_Record_Type) is
   begin
      Bind (DB, 1, Item.Lease_Id);
      Bind (DB, 2, Item.Month);
      Bind (DB, 3, Item.Base_Rent);
      Bind (DB, 4, Item.Service_Charges);
      Bind (DB, 5, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Rent_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Lease_Id => Read_Id (DB, 2),
              Month => Read_Time (DB, 3),
              Base_Rent => Read_Amount (DB, 4),
              Service_Charges => Read_Amount (DB, 5),
              Info => Read_Text (DB, 6));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Rent_Record_Type,
      Vectors     => Rent_Vectors,
      Table_Name  => "rents",
      Columns     => "lease_id, rent_month, base_rent_centi, service_charges_centi, info",
      Entity_Name => "Rent",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Rent_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Rent_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   function Get_List return Rent_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Rent;
