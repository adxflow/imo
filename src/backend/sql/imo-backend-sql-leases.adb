with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Leases is
   use SQL_Drivers;

   function Get_Id (Item : Lease_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Lease_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Lease_Record_Type) is
   begin
      Bind (DB, 1, Item.Unit_Id);
      Bind (DB, 2, Item.Tenant_Id);
      Bind (DB, 3, Item.Start_Date);
      Bind (DB, 4, Item.End_Date);
      Bind (DB, 5, Item.Base_Rent);
      Bind (DB, 6, Item.Service_Charges);
      Bind (DB, 7, Item.Deposit);
      Bind (DB, 8, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Lease_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Unit_Id => Read_Id (DB, 1),
              Tenant_Id => Read_Id (DB, 2),
              Start_Date => Read_Time (DB, 3),
              End_Date => Read_Time (DB, 4),
              Base_Rent => Read_Amount (DB, 5),
              Service_Charges => Read_Amount (DB, 6),
              Deposit => Read_Amount (DB, 7),
              Info => Read_Text (DB, 8));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Lease_Record_Type,
      Vectors     => Lease_Vectors,
      Table_Name  => "leases",
      Columns     => "unit_id, tenant_id, start_date, end_date, base_rent_centi, service_charges_centi, deposit_centi, info",
      Entity_Name => "Lease",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Lease_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Lease_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Lease_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Leases;
