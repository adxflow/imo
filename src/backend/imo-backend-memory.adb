with IMO.Backend.Memory_Storage;

package body IMO.Backend.Memory is

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Building_Meter_Readings.Clear;
      Store.Unit_Meter_Readings.Clear;
      Store.Building_Meters.Clear;
      Store.Unit_Meters.Clear;
      Store.Metertypes.Clear;
      Store.Units.Clear;
      Store.Billing.Clear;
      Store.Deposits.Clear;
      Store.Payments.Clear;
      Store.Rents.Clear;
      Store.Leases.Clear;
      Store.Tenants.Clear;
      Store.Invoices.Clear;
      Store.Buildings.Clear;
      Store.Properties.Clear;
      -- Keep the ID sequence across application sessions.
   end Reset;

   overriding procedure Shutdown (Store : in out Memory_Type) is
   begin
      Reset (Store);
   end Shutdown;

   function Get_Id (Item : Property_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Property_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Property_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Property_Record_Type,
      Vectors     => Property_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Property");

   overriding procedure Save_Property
     (Store : in out Memory_Type; Item : in out Property_Record_Type)
   is
   begin
      Property_Storage.Save (Store.Properties, Item, Store.Last_Id);
   end Save_Property;

   overriding function Get_Property
     (Store : Memory_Type; Id : Id_Type) return Property_Record_Type is
     (Property_Storage.Get (Store.Properties, Id));

   overriding procedure Delete_Property (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Property_Storage.Delete (Store.Properties, Id);
   end Delete_Property;

   overriding function Get_Property_List (Store : Memory_Type) return Property_Vectors.Vector is
     (Store.Properties);

   function Get_Id (Item : Building_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Building_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Building_Record_Type,
      Vectors     => Building_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Building");

   overriding procedure Save_Building
     (Store : in out Memory_Type; Item : in out Building_Record_Type)
   is
   begin
      Building_Storage.Save (Store.Buildings, Item, Store.Last_Id);
   end Save_Building;

   overriding function Get_Building
     (Store : Memory_Type; Id : Id_Type) return Building_Record_Type is
     (Building_Storage.Get (Store.Buildings, Id));

   overriding procedure Delete_Building (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Building_Storage.Delete (Store.Buildings, Id);
   end Delete_Building;

   overriding function Get_Building_List (Store : Memory_Type) return Building_Vectors.Vector is
     (Store.Buildings);

   function Get_Id (Item : Unit_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Unit_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Unit_Record_Type,
      Vectors     => Unit_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Unit");

   overriding procedure Save_Unit
     (Store : in out Memory_Type; Item : in out Unit_Record_Type)
   is
   begin
      Unit_Storage.Save (Store.Units, Item, Store.Last_Id);
   end Save_Unit;

   overriding function Get_Unit
     (Store : Memory_Type; Id : Id_Type) return Unit_Record_Type is
     (Unit_Storage.Get (Store.Units, Id));

   overriding procedure Delete_Unit (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Unit_Storage.Delete (Store.Units, Id);
   end Delete_Unit;

   overriding function Get_Unit_List (Store : Memory_Type) return Unit_Vectors.Vector is
     (Store.Units);

   function Get_Id (Item : Metertype_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Metertype_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Metertype_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Metertype_Record_Type,
      Vectors     => Metertype_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Metertype");

   overriding procedure Save_Metertype
     (Store : in out Memory_Type; Item : in out Metertype_Record_Type)
   is
   begin
      Metertype_Storage.Save (Store.Metertypes, Item, Store.Last_Id);
   end Save_Metertype;

   overriding function Get_Metertype
     (Store : Memory_Type; Id : Id_Type) return Metertype_Record_Type is
     (Metertype_Storage.Get (Store.Metertypes, Id));

   overriding procedure Delete_Metertype (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Metertype_Storage.Delete (Store.Metertypes, Id);
   end Delete_Metertype;

   overriding function Get_Metertype_List (Store : Memory_Type) return Metertype_Vectors.Vector is
     (Store.Metertypes);

   function Get_Id (Item : Building_Meter_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Building_Meter_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Building_Meter_Record_Type,
      Vectors     => Building_Meter_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Building_Meter");

   overriding procedure Save_Building_Meter
     (Store : in out Memory_Type; Item : in out Building_Meter_Record_Type)
   is
   begin
      Building_Meter_Storage.Save (Store.Building_Meters, Item, Store.Last_Id);
   end Save_Building_Meter;

   overriding function Get_Building_Meter
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Record_Type is
     (Building_Meter_Storage.Get (Store.Building_Meters, Id));

   overriding procedure Delete_Building_Meter (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Building_Meter_Storage.Delete (Store.Building_Meters, Id);
   end Delete_Building_Meter;

   overriding function Get_Building_Meter_List (Store : Memory_Type) return Building_Meter_Vectors.Vector is
     (Store.Building_Meters);

   function Get_Id (Item : Building_Meter_Reading_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Reading_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Building_Meter_Reading_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Building_Meter_Reading_Record_Type,
      Vectors     => Building_Meter_Reading_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Building_Meter_Reading");

   overriding procedure Save_Building_Meter_Reading
     (Store : in out Memory_Type; Item : in out Building_Meter_Reading_Record_Type)
   is
   begin
      Building_Meter_Reading_Storage.Save (Store.Building_Meter_Readings, Item, Store.Last_Id);
   end Save_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type is
     (Building_Meter_Reading_Storage.Get (Store.Building_Meter_Readings, Id));

   overriding procedure Delete_Building_Meter_Reading (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Building_Meter_Reading_Storage.Delete (Store.Building_Meter_Readings, Id);
   end Delete_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading_List (Store : Memory_Type) return Building_Meter_Reading_Vectors.Vector is
     (Store.Building_Meter_Readings);

   function Get_Id (Item : Unit_Meter_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Meter_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Unit_Meter_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Unit_Meter_Record_Type,
      Vectors     => Unit_Meter_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Unit_Meter");

   overriding procedure Save_Unit_Meter
     (Store : in out Memory_Type; Item : in out Unit_Meter_Record_Type)
   is
   begin
      Unit_Meter_Storage.Save (Store.Unit_Meters, Item, Store.Last_Id);
   end Save_Unit_Meter;

   overriding function Get_Unit_Meter
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Record_Type is
     (Unit_Meter_Storage.Get (Store.Unit_Meters, Id));

   overriding procedure Delete_Unit_Meter (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Unit_Meter_Storage.Delete (Store.Unit_Meters, Id);
   end Delete_Unit_Meter;

   overriding function Get_Unit_Meter_List (Store : Memory_Type) return Unit_Meter_Vectors.Vector is
     (Store.Unit_Meters);

   function Get_Id (Item : Unit_Meter_Reading_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Meter_Reading_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Unit_Meter_Reading_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Unit_Meter_Reading_Record_Type,
      Vectors     => Unit_Meter_Reading_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Unit_Meter_Reading");

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out Memory_Type; Item : in out Unit_Meter_Reading_Record_Type)
   is
   begin
      Unit_Meter_Reading_Storage.Save (Store.Unit_Meter_Readings, Item, Store.Last_Id);
   end Save_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type is
     (Unit_Meter_Reading_Storage.Get (Store.Unit_Meter_Readings, Id));

   overriding procedure Delete_Unit_Meter_Reading (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Unit_Meter_Reading_Storage.Delete (Store.Unit_Meter_Readings, Id);
   end Delete_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading_List (Store : Memory_Type) return Unit_Meter_Reading_Vectors.Vector is
     (Store.Unit_Meter_Readings);

   function Get_Id (Item : Invoice_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Invoice_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Invoice_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Invoice_Record_Type,
      Vectors     => Invoice_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Invoice");

   overriding procedure Save_Invoice
     (Store : in out Memory_Type; Item : in out Invoice_Record_Type)
   is
   begin
      Invoice_Storage.Save (Store.Invoices, Item, Store.Last_Id);
   end Save_Invoice;

   overriding function Get_Invoice
     (Store : Memory_Type; Id : Id_Type) return Invoice_Record_Type is
     (Invoice_Storage.Get (Store.Invoices, Id));

   overriding procedure Delete_Invoice (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Invoice_Storage.Delete (Store.Invoices, Id);
   end Delete_Invoice;

   overriding function Get_Invoice_List (Store : Memory_Type) return Invoice_Vectors.Vector is
     (Store.Invoices);

   function Get_Id (Item : Tenant_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Tenant_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Tenant_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Tenant_Record_Type,
      Vectors     => Tenant_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Tenant");

   overriding procedure Save_Tenant
     (Store : in out Memory_Type; Item : in out Tenant_Record_Type)
   is
   begin
      Tenant_Storage.Save (Store.Tenants, Item, Store.Last_Id);
   end Save_Tenant;

   overriding function Get_Tenant
     (Store : Memory_Type; Id : Id_Type) return Tenant_Record_Type is
     (Tenant_Storage.Get (Store.Tenants, Id));

   overriding procedure Delete_Tenant (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Tenant_Storage.Delete (Store.Tenants, Id);
   end Delete_Tenant;

   overriding function Get_Tenant_List (Store : Memory_Type) return Tenant_Vectors.Vector is
     (Store.Tenants);

   function Get_Id (Item : Lease_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Lease_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Lease_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Lease_Record_Type,
      Vectors     => Lease_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Lease");

   overriding procedure Save_Lease
     (Store : in out Memory_Type; Item : in out Lease_Record_Type)
   is
   begin
      Lease_Storage.Save (Store.Leases, Item, Store.Last_Id);
   end Save_Lease;

   overriding function Get_Lease
     (Store : Memory_Type; Id : Id_Type) return Lease_Record_Type is
     (Lease_Storage.Get (Store.Leases, Id));

   overriding procedure Delete_Lease (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Lease_Storage.Delete (Store.Leases, Id);
   end Delete_Lease;

   overriding function Get_Lease_List (Store : Memory_Type) return Lease_Vectors.Vector is
     (Store.Leases);

   function Get_Id (Item : Rent_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Rent_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Rent_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Rent_Record_Type,
      Vectors     => Rent_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Rent");

   overriding procedure Save_Rent
     (Store : in out Memory_Type; Item : in out Rent_Record_Type)
   is
   begin
      Rent_Storage.Save (Store.Rents, Item, Store.Last_Id);
   end Save_Rent;

   overriding function Get_Rent
     (Store : Memory_Type; Id : Id_Type) return Rent_Record_Type is
     (Rent_Storage.Get (Store.Rents, Id));

   overriding procedure Delete_Rent (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Rent_Storage.Delete (Store.Rents, Id);
   end Delete_Rent;

   overriding function Get_Rent_List (Store : Memory_Type) return Rent_Vectors.Vector is
     (Store.Rents);

   function Get_Id (Item : Payment_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Payment_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Payment_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Payment_Record_Type,
      Vectors     => Payment_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Payment");

   overriding procedure Save_Payment
     (Store : in out Memory_Type; Item : in out Payment_Record_Type)
   is
   begin
      Payment_Storage.Save (Store.Payments, Item, Store.Last_Id);
   end Save_Payment;

   overriding function Get_Payment
     (Store : Memory_Type; Id : Id_Type) return Payment_Record_Type is
     (Payment_Storage.Get (Store.Payments, Id));

   overriding procedure Delete_Payment (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Payment_Storage.Delete (Store.Payments, Id);
   end Delete_Payment;

   overriding function Get_Payment_List (Store : Memory_Type) return Payment_Vectors.Vector is
     (Store.Payments);

   function Get_Id (Item : Deposit_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Deposit_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Deposit_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Deposit_Record_Type,
      Vectors     => Deposit_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Deposit");

   overriding procedure Save_Deposit
     (Store : in out Memory_Type; Item : in out Deposit_Record_Type)
   is
   begin
      Deposit_Storage.Save (Store.Deposits, Item, Store.Last_Id);
   end Save_Deposit;

   overriding function Get_Deposit
     (Store : Memory_Type; Id : Id_Type) return Deposit_Record_Type is
     (Deposit_Storage.Get (Store.Deposits, Id));

   overriding procedure Delete_Deposit (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Deposit_Storage.Delete (Store.Deposits, Id);
   end Delete_Deposit;

   overriding function Get_Deposit_List (Store : Memory_Type) return Deposit_Vectors.Vector is
     (Store.Deposits);

   function Get_Id (Item : Billing_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Billing_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Billing_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Billing_Record_Type,
      Vectors     => Billing_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Billing");

   overriding procedure Save_Billing
     (Store : in out Memory_Type; Item : in out Billing_Record_Type)
   is
   begin
      Billing_Storage.Save (Store.Billing, Item, Store.Last_Id);
   end Save_Billing;

   overriding function Get_Billing
     (Store : Memory_Type; Id : Id_Type) return Billing_Record_Type is
     (Billing_Storage.Get (Store.Billing, Id));

   overriding procedure Delete_Billing (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Billing_Storage.Delete (Store.Billing, Id);
   end Delete_Billing;

   overriding function Get_Billing_List (Store : Memory_Type) return Billing_Vectors.Vector is
     (Store.Billing);

end IMO.Backend.Memory;
