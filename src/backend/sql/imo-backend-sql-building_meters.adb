with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Building_Meters is
   use SQL_Drivers;

   function Get_Id (Item : Building_Meter_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Building_Meter_Record_Type) is
   begin
      Bind (DB, 1, Item.Building_Id);
      Bind (DB, 2, Item.Metertype_Id);
      Bind (DB, 3, Item.Number);
      Bind (DB, 4, Item.Installed_At);
      Bind (DB, 5, Item.Removed_At);
      Bind (DB, 6, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Building_Meter_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Building_Id => Read_Id (DB, 1),
              Metertype_Id => Read_Id (DB, 2),
              Number => Read_Text (DB, 3),
              Installed_At => Read_Time (DB, 4),
              Removed_At => Read_Time (DB, 5),
              Info => Read_Text (DB, 6));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Building_Meter_Record_Type,
      Vectors     => Building_Meter_Vectors,
      Table_Name  => "building_meters",
      Columns     => "building_id, metertype_id, meter_number, installed_at, removed_at, info",
      Entity_Name => "Building_Meter",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Building_Meter_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Building_Meter_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Building_Meter_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Building_Meters;
