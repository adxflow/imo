with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Properties is
   use SQL_Drivers;

   function Get_Id (Item : Property_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Property_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Property_Record_Type) is
   begin
      Bind (DB, 1, Item.Name);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Property_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Name => Read_Text (DB, 1));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Property_Record_Type,
      Vectors     => Property_Vectors,
      Table_Name  => "properties",
      Columns     => "name",
      Entity_Name => "Property",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Property_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Property_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Property_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Properties;
