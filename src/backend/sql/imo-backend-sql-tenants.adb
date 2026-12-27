with IMO.Backend.SQL_Storage;
with IMO.Backend.SQL_Values; use IMO.Backend.SQL_Values;

package body IMO.Backend.SQL.Tenants is
   use SQL_Drivers;

   function Get_Id (Item : Tenant_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Tenant_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   procedure Bind_Record (DB : in out Connection_Type'Class; Item : Tenant_Record_Type) is
   begin
      Bind (DB, 1, Item.Salutation);
      Bind (DB, 2, Item.First_Name);
      Bind (DB, 3, Item.Last_Name);
      Bind (DB, 4, Item.Email);
      Bind (DB, 5, Item.Phone);
      Bind (DB, 6, Item.Account_Name);
      Bind (DB, 7, Item.IBAN);
      Bind (DB, 8, Item.BIC);
      Bind (DB, 9, Item.Info);
   end Bind_Record;

   function Read_Record (DB : Connection_Type'Class) return Tenant_Record_Type is
   begin
      return (Id => Read_Id (DB, 0),
              Salutation => Read_Text (DB, 1),
              First_Name => Read_Text (DB, 2),
              Last_Name => Read_Text (DB, 3),
              Email => Read_Text (DB, 4),
              Phone => Read_Text (DB, 5),
              Account_Name => Read_Text (DB, 6),
              IBAN => Read_Text (DB, 7),
              BIC => Read_Text (DB, 8),
              Info => Read_Text (DB, 9));
   end Read_Record;

   package Storage is new IMO.Backend.SQL_Storage
     (Record_Type => Tenant_Record_Type,
      Vectors     => Tenant_Vectors,
      Table_Name  => "tenants",
      Columns     => "salutation, first_name, last_name, email, phone, account_name, iban, bic, info",
      Entity_Name => "Tenant",
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Bind_Record => Bind_Record,
      Read_Record => Read_Record);

   procedure Save (DB : in out Connection_Type'Class; Item : in out Tenant_Record_Type)
     renames Storage.Save;
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Tenant_Record_Type
     renames Storage.Get;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type) renames Storage.Delete;
   function Get_List (DB : in out Connection_Type'Class) return Tenant_Vectors.Vector
     renames Storage.Get_List;
end IMO.Backend.SQL.Tenants;
