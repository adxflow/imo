with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Billing is
   use SQL_Drivers;

   function Get_Id (Item : Billing_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Billing_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Billing_Record_Type) is
   begin
      Bind (DB, 1, Item.Lease_Id);
      Bind (DB, 2, Item.Start_Date);
      Bind (DB, 3, Item.End_Date);
      Bind (DB, 4, Item.Costs);
      Bind (DB, 5, Item.Prepayments);
      Bind (DB, 6, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Billing_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Lease_Id => Read_Id (DB, 1),
              Start_Date => Read_Time (DB, 2),
              End_Date => Read_Time (DB, 3),
              Costs => Read_Amount (DB, 4),
              Prepayments => Read_Amount (DB, 5),
              Info => Read_Text (DB, 6));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Billing_Record_Type,
      Vectors     => Billing_Vectors,
      Table_Name  => "billing",
      Columns     => "lease_id, start_date, end_date, costs_centi, prepayments_centi, info",
      Entity_Name => "Billing",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Billing_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Billing_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Billing_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Billing;
