with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Building_Meter_Readings is
   use SQL_Drivers;

   function Get_Id (Item : Building_Meter_Reading_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Reading_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Building_Meter_Reading_Record_Type) is
   begin
      Bind (DB, 1, Item.Building_Meter_Id);
      Bind (DB, 2, Item.Date);
      Bind (DB, 3, Item.Value);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Building_Meter_Reading_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Building_Meter_Id => Read_Id (DB, 1),
              Date => Read_Time (DB, 2),
              Value => Read_Reading (DB, 3));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Building_Meter_Reading_Record_Type,
      Vectors     => Building_Meter_Reading_Vectors,
      Table_Name  => "building_meter_readings",
      Columns     => "building_meter_id, reading_date, reading_value_units",
      Entity_Name => "Building_Meter_Reading",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Building_Meter_Reading_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Building_Meter_Reading_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Building_Meter_Reading_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Building_Meter_Readings;
