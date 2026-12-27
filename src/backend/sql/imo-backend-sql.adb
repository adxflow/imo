with IMO.Backend.SQL.Tenants;
with IMO.Backend.SQL.Leases;
with IMO.Backend.SQL.Rents;
with IMO.Backend.SQL.Payments;
with IMO.Backend.SQL.Deposits;
with IMO.Backend.SQL.Billing;
with IMO.Backend.SQL.Invoices;
with Ada.Finalization;
with IMO.Backend.SQL.Properties;
with IMO.Backend.SQL.Buildings;
with IMO.Backend.SQL.Units;
with IMO.Backend.SQL.Metertypes;
with IMO.Backend.SQL.Building_Meters;
with IMO.Backend.SQL.Building_Meter_Readings;
with IMO.Backend.SQL.Unit_Meters;
with IMO.Backend.SQL.Unit_Meter_Readings;

package body IMO.Backend.SQL is
   use type SQL_Drivers.Connection_Access;

   -- Serialize complete backend operations, including connection lifecycle.
   -- A package-wide lock also works for the constant Store view of getters.
   protected Lock is
      entry Acquire;
      procedure Release;
   private
      Locked : Boolean := False;
   end Lock;

   protected body Lock is
      entry Acquire when not Locked is
      begin
         Locked := True;
      end Acquire;

      procedure Release is
      begin
         Locked := False;
      end Release;
   end Lock;

   type Lock_Guard_Type is new Ada.Finalization.Limited_Controlled with record
      Acquired : Boolean := False;
   end record;

   overriding procedure Initialize (Guard : in out Lock_Guard_Type);
   overriding procedure Finalize (Guard : in out Lock_Guard_Type);

   overriding procedure Initialize (Guard : in out Lock_Guard_Type) is
   begin
      Lock.Acquire;
      Guard.Acquired := True;
   end Initialize;

   overriding procedure Finalize (Guard : in out Lock_Guard_Type) is
   begin
      if Guard.Acquired then
         Lock.Release;
         Guard.Acquired := False;
      end if;
   end Finalize;


   function Connection (Store : SQL_Type) return not null SQL_Drivers.Connection_Access is
   begin
      if Store.DB = null or else not Store.DB.all.Is_Open then
         raise State_Error with "SQL backend has no open connection";
      end if;
      return Store.DB;
   end Connection;

   procedure Configure (Store : in out SQL_Type; DB : not null SQL_Drivers.Connection_Access) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      if Store.DB /= null or else not DB.all.Is_Open then
         raise State_Error with "SQL backend is already configured or connection is closed";
      end if;
      Store.DB := DB;
   end Configure;

   overriding procedure Reset (Store : in out SQL_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      -- Persistent initialization must never clear business data.
      Connection (Store).all.Release;
   end Reset;

   overriding procedure Shutdown (Store : in out SQL_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      if Store.DB /= null then
         Store.DB.all.Close;
         Store.DB := null;
      end if;
   end Shutdown;

   overriding procedure Save_Property
     (Store : in out SQL_Type; Item : in out Property_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Properties.Save (Connection (Store).all, Item);
   end Save_Property;

   overriding function Get_Property
     (Store : SQL_Type; Id : Id_Type) return Property_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Properties.Get (Connection (Store).all, Id);
   end Get_Property;

   overriding procedure Delete_Property (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Properties.Delete (Connection (Store).all, Id);
   end Delete_Property;

   overriding function Get_Property_List (Store : SQL_Type) return Property_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Properties.Get_List (Connection (Store).all);
   end Get_Property_List;

   overriding procedure Save_Building
     (Store : in out SQL_Type; Item : in out Building_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Buildings.Save (Connection (Store).all, Item);
   end Save_Building;

   overriding function Get_Building
     (Store : SQL_Type; Id : Id_Type) return Building_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Buildings.Get (Connection (Store).all, Id);
   end Get_Building;

   overriding procedure Delete_Building (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Buildings.Delete (Connection (Store).all, Id);
   end Delete_Building;

   overriding function Get_Building_List (Store : SQL_Type) return Building_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Buildings.Get_List (Connection (Store).all);
   end Get_Building_List;

   overriding procedure Save_Unit
     (Store : in out SQL_Type; Item : in out Unit_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Units.Save (Connection (Store).all, Item);
   end Save_Unit;

   overriding function Get_Unit
     (Store : SQL_Type; Id : Id_Type) return Unit_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Units.Get (Connection (Store).all, Id);
   end Get_Unit;

   overriding procedure Delete_Unit (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Units.Delete (Connection (Store).all, Id);
   end Delete_Unit;

   overriding function Get_Unit_List (Store : SQL_Type) return Unit_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Units.Get_List (Connection (Store).all);
   end Get_Unit_List;

   overriding procedure Save_Metertype
     (Store : in out SQL_Type; Item : in out Metertype_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Metertypes.Save (Connection (Store).all, Item);
   end Save_Metertype;

   overriding function Get_Metertype
     (Store : SQL_Type; Id : Id_Type) return Metertype_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Metertypes.Get (Connection (Store).all, Id);
   end Get_Metertype;

   overriding procedure Delete_Metertype (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Metertypes.Delete (Connection (Store).all, Id);
   end Delete_Metertype;

   overriding function Get_Metertype_List (Store : SQL_Type) return Metertype_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Metertypes.Get_List (Connection (Store).all);
   end Get_Metertype_List;

   overriding procedure Save_Building_Meter
     (Store : in out SQL_Type; Item : in out Building_Meter_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Building_Meters.Save (Connection (Store).all, Item);
   end Save_Building_Meter;

   overriding function Get_Building_Meter
     (Store : SQL_Type; Id : Id_Type) return Building_Meter_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Building_Meters.Get (Connection (Store).all, Id);
   end Get_Building_Meter;

   overriding procedure Delete_Building_Meter (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Building_Meters.Delete (Connection (Store).all, Id);
   end Delete_Building_Meter;

   overriding function Get_Building_Meter_List (Store : SQL_Type) return Building_Meter_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Building_Meters.Get_List (Connection (Store).all);
   end Get_Building_Meter_List;

   overriding procedure Save_Building_Meter_Reading
     (Store : in out SQL_Type; Item : in out Building_Meter_Reading_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Building_Meter_Readings.Save (Connection (Store).all, Item);
   end Save_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading
     (Store : SQL_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Building_Meter_Readings.Get (Connection (Store).all, Id);
   end Get_Building_Meter_Reading;

   overriding procedure Delete_Building_Meter_Reading (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Building_Meter_Readings.Delete (Connection (Store).all, Id);
   end Delete_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading_List (Store : SQL_Type) return Building_Meter_Reading_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Building_Meter_Readings.Get_List (Connection (Store).all);
   end Get_Building_Meter_Reading_List;

   overriding procedure Save_Unit_Meter
     (Store : in out SQL_Type; Item : in out Unit_Meter_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Unit_Meters.Save (Connection (Store).all, Item);
   end Save_Unit_Meter;

   overriding function Get_Unit_Meter
     (Store : SQL_Type; Id : Id_Type) return Unit_Meter_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Unit_Meters.Get (Connection (Store).all, Id);
   end Get_Unit_Meter;

   overriding procedure Delete_Unit_Meter (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Unit_Meters.Delete (Connection (Store).all, Id);
   end Delete_Unit_Meter;

   overriding function Get_Unit_Meter_List (Store : SQL_Type) return Unit_Meter_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Unit_Meters.Get_List (Connection (Store).all);
   end Get_Unit_Meter_List;

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out SQL_Type; Item : in out Unit_Meter_Reading_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Unit_Meter_Readings.Save (Connection (Store).all, Item);
   end Save_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading
     (Store : SQL_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Unit_Meter_Readings.Get (Connection (Store).all, Id);
   end Get_Unit_Meter_Reading;

   overriding procedure Delete_Unit_Meter_Reading (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Unit_Meter_Readings.Delete (Connection (Store).all, Id);
   end Delete_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading_List (Store : SQL_Type) return Unit_Meter_Reading_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Unit_Meter_Readings.Get_List (Connection (Store).all);
   end Get_Unit_Meter_Reading_List;

   overriding procedure Save_Invoice
     (Store : in out SQL_Type; Item : in out Invoice_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Invoices.Save (Connection (Store).all, Item);
   end Save_Invoice;

   overriding function Get_Invoice
     (Store : SQL_Type; Id : Id_Type) return Invoice_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Invoices.Get (Connection (Store).all, Id);
   end Get_Invoice;

   overriding procedure Delete_Invoice (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Invoices.Delete (Connection (Store).all, Id);
   end Delete_Invoice;

   overriding function Get_Invoice_List (Store : SQL_Type) return Invoice_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Invoices.Get_List (Connection (Store).all);
   end Get_Invoice_List;

   overriding procedure Save_Tenant
     (Store : in out SQL_Type; Item : in out Tenant_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Tenants.Save (Connection (Store).all, Item);
   end Save_Tenant;

   overriding function Get_Tenant
     (Store : SQL_Type; Id : Id_Type) return Tenant_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Tenants.Get (Connection (Store).all, Id);
   end Get_Tenant;

   overriding procedure Delete_Tenant (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Tenants.Delete (Connection (Store).all, Id);
   end Delete_Tenant;

   overriding function Get_Tenant_List (Store : SQL_Type) return Tenant_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Tenants.Get_List (Connection (Store).all);
   end Get_Tenant_List;

   overriding procedure Save_Lease
     (Store : in out SQL_Type; Item : in out Lease_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Leases.Save (Connection (Store).all, Item);
   end Save_Lease;

   overriding function Get_Lease
     (Store : SQL_Type; Id : Id_Type) return Lease_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Leases.Get (Connection (Store).all, Id);
   end Get_Lease;

   overriding procedure Delete_Lease (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Leases.Delete (Connection (Store).all, Id);
   end Delete_Lease;

   overriding function Get_Lease_List (Store : SQL_Type) return Lease_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Leases.Get_List (Connection (Store).all);
   end Get_Lease_List;

   overriding procedure Save_Rent
     (Store : in out SQL_Type; Item : in out Rent_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Rents.Save (Connection (Store).all, Item);
   end Save_Rent;

   overriding function Get_Rent
     (Store : SQL_Type; Id : Id_Type) return Rent_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Rents.Get (Connection (Store).all, Id);
   end Get_Rent;

   overriding procedure Delete_Rent (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Rents.Delete (Connection (Store).all, Id);
   end Delete_Rent;

   overriding function Get_Rent_List (Store : SQL_Type) return Rent_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Rents.Get_List (Connection (Store).all);
   end Get_Rent_List;

   overriding procedure Save_Payment
     (Store : in out SQL_Type; Item : in out Payment_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Payments.Save (Connection (Store).all, Item);
   end Save_Payment;

   overriding function Get_Payment
     (Store : SQL_Type; Id : Id_Type) return Payment_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Payments.Get (Connection (Store).all, Id);
   end Get_Payment;

   overriding procedure Delete_Payment (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Payments.Delete (Connection (Store).all, Id);
   end Delete_Payment;

   overriding function Get_Payment_List (Store : SQL_Type) return Payment_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Payments.Get_List (Connection (Store).all);
   end Get_Payment_List;

   overriding procedure Save_Deposit
     (Store : in out SQL_Type; Item : in out Deposit_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Deposits.Save (Connection (Store).all, Item);
   end Save_Deposit;

   overriding function Get_Deposit
     (Store : SQL_Type; Id : Id_Type) return Deposit_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Deposits.Get (Connection (Store).all, Id);
   end Get_Deposit;

   overriding procedure Delete_Deposit (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Deposits.Delete (Connection (Store).all, Id);
   end Delete_Deposit;

   overriding function Get_Deposit_List (Store : SQL_Type) return Deposit_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Deposits.Get_List (Connection (Store).all);
   end Get_Deposit_List;

   overriding procedure Save_Billing
     (Store : in out SQL_Type; Item : in out Billing_Record_Type)
   is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Billing.Save (Connection (Store).all, Item);
   end Save_Billing;

   overriding function Get_Billing
     (Store : SQL_Type; Id : Id_Type) return Billing_Record_Type is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Billing.Get (Connection (Store).all, Id);
   end Get_Billing;

   overriding procedure Delete_Billing (Store : in out SQL_Type; Id : Id_Type) is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      SQL.Billing.Delete (Connection (Store).all, Id);
   end Delete_Billing;

   overriding function Get_Billing_List (Store : SQL_Type) return Billing_Vectors.Vector is
      Guard : Lock_Guard_Type;
      pragma Unreferenced (Guard);
   begin
      return SQL.Billing.Get_List (Connection (Store).all);
   end Get_Billing_List;

end IMO.Backend.SQL;
