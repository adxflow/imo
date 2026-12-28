with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Invoices is
   use SQL_Drivers;

   function Get_Id (Item : Invoice_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Invoice_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Invoice_Record_Type) is
   begin
      Bind (DB, 1, Item.Building_Id);
      Bind (DB, 2, Item.Number);
      Bind (DB, 3, Item.Date);
      Bind (DB, 4, Item.Due_Date);
      Bind (DB, 5, Item.Supplier);
      Bind (DB, 6, Item.Amount);
      Bind (DB, 7, Item.Info);
      Bind (DB, 8, Item.Allocatable);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Invoice_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Building_Id => Read_Id (DB, 1),
              Number => Read_Text (DB, 2),
              Date => Read_Time (DB, 3),
              Due_Date => Read_Time (DB, 4),
              Supplier => Read_Text (DB, 5),
              Amount => Read_Amount (DB, 6),
              Info => Read_Text (DB, 7),
              Allocatable => Read_Boolean (DB, 8));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Invoice_Record_Type,
      Vectors     => Invoice_Vectors,
      Table_Name  => "invoices",
      Columns     => "building_id, invoice_number, invoice_date, due_date, supplier, amount_centi, info, allocatable",
      Entity_Name => "Invoice",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Invoice_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Invoice_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Invoice_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Invoices;
