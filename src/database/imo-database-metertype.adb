with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Metertype is
   function Get_Id (Item : Metertype_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Metertype_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Metertype_Record_Type) is
   begin
      Bind (DB, 1, Item.Name);
      Bind (DB, 2, Item.Unit);
   end Bind_Record;

   function Read_Record (DB : Statement_Type'Class) return Metertype_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Name => Read_Text (DB, 2),
              Unit => Read_Text (DB, 3));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Metertype_Record_Type,
      Vectors     => Metertype_Vectors,
      Table_Name  => "metertypes",
      Columns     => "name, measurement_unit",
      Entity_Name => "Metertype",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Metertype_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Metertype_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   function Get_List return Metertype_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Metertype;
