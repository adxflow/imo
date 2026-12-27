with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Units is
   use SQL_Drivers;

   function Get_Id (Item : Unit_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Unit_Record_Type) is
   begin
      Bind (DB, 1, Item.Building_Id);
      Bind (DB, 2, Item.Name);
      Bind (DB, 3, Item.Area);
      Bind (DB, 4, Item.Floor);
      Bind (DB, 5, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Unit_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Building_Id => Read_Id (DB, 1),
              Name => Read_Text (DB, 2),
              Area => Read_Area (DB, 3),
              Floor => Read_Integer (DB, 4),
              Info => Read_Text (DB, 5));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Unit_Record_Type,
      Vectors     => Unit_Vectors,
      Table_Name  => "units",
      Columns     => "building_id, name, area_centi, floor_number, info",
      Entity_Name => "Unit",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Unit_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Unit_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Unit_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Units;
