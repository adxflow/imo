with IMO.Database.Storage;
with IMO.Database.Values; use IMO.Database.Values;

package body IMO.Database.Invoice is
   function Get_Id (Item : Invoice_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Invoice_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Statement_Type'Class; Item : Invoice_Record_Type) is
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

   function Read_Record (DB : Statement_Type'Class) return Invoice_Record_Type is
   begin
      return (Id => Read_Id (DB, 1),
              Building_Id => Read_Id (DB, 2),
              Number => Read_Text (DB, 3),
              Date => Read_Time (DB, 4),
              Due_Date => Read_Time (DB, 5),
              Supplier => Read_Text (DB, 6),
              Amount => Read_Amount (DB, 7),
              Info => Read_Text (DB, 8),
              Allocatable => Read_Boolean (DB, 9));
   end Read_Record;

   package Storage is new IMO.Database.Storage
     (Record_Type => Invoice_Record_Type,
      Vectors     => Invoice_Vectors,
      Table_Name  => "invoices",
      Columns     => "building_id, invoice_number, invoice_date, due_date, supplier, amount_centi, info, allocatable",
      Entity_Name => "Invoice",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (Item : in out Invoice_Record_Type)
     renames Storage.Save;
   function Get (Id : Id_Type) return Invoice_Record_Type
     renames Storage.Get;
   procedure Delete (Id : Id_Type) renames Storage.Delete;
   function Get_List return Invoice_Vectors.Vector
     renames Storage.Get_List;
end IMO.Database.Invoice;
