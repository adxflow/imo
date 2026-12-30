with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Building_Meter is
   function Get_Id (Item : Building_Meter_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Building_Meter_Record_Type) is
   begin
      Bind (DB, 1, Item.Building_Id);
      Bind (DB, 2, Item.Metertype_Id);
      Bind (DB, 3, Item.Number);
      Bind (DB, 4, Item.Installed_At);
      Bind (DB, 5, Item.Removed_At);
      Bind (DB, 6, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Building_Meter_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Building_Id => Read_Id (DB, 2),
              Metertype_Id => Read_Id (DB, 3),
              Number => Read_Text (DB, 4),
              Installed_At => Read_Time (DB, 5),
              Removed_At => Read_Time (DB, 6),
              Info => Read_Text (DB, 7));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Building_Meter_Record_Type,
      Vectors     => Building_Meter_Vectors,
      Table_Name  => "building_meters",
      Columns     => "building_id, metertype_id, meter_number, installed_at, removed_at, info",
      Entity_Name => "Building_Meter",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Building_Meter_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Building_Meter_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   function Get_List return Building_Meter_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Building_Meter;
