with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Buildings is
   use SQL_Drivers;

   function Get_Id (Item : Building_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Building_Record_Type) is
   begin
      Bind (DB, 1, Item.Property_Id);
      Bind (DB, 2, Item.Name);
      Bind (DB, 3, Item.Street);
      Bind (DB, 4, Item.Postal_Code);
      Bind (DB, 5, Item.City);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Building_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Property_Id => Read_Id (DB, 1),
              Name => Read_Text (DB, 2),
              Street => Read_Text (DB, 3),
              Postal_Code => Read_Text (DB, 4),
              City => Read_Text (DB, 5));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Building_Record_Type,
      Vectors     => Building_Vectors,
      Table_Name  => "buildings",
      Columns     => "property_id, name, street, postal_code, city",
      Entity_Name => "Building",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Building_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Building_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Building_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Buildings;
