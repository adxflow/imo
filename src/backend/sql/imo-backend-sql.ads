with IMO.Backend.SQL_Drivers;

package IMO.Backend.SQL is
   type SQL_Type is new Backend_Type with private;

   procedure Configure (Store : in out SQL_Type; DB : not null SQL_Drivers.Connection_Access);
   overriding procedure Reset (Store : in out SQL_Type);
   overriding procedure Shutdown (Store : in out SQL_Type);

   overriding procedure Save_Property
     (Store : in out SQL_Type; Item : in out Property_Record_Type);
   overriding function Get_Property
     (Store : SQL_Type; Id : Id_Type) return Property_Record_Type;
   overriding procedure Delete_Property (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Property_List (Store : SQL_Type) return Property_Vectors.Vector;

   overriding procedure Save_Building
     (Store : in out SQL_Type; Item : in out Building_Record_Type);
   overriding function Get_Building
     (Store : SQL_Type; Id : Id_Type) return Building_Record_Type;
   overriding procedure Delete_Building (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Building_List (Store : SQL_Type) return Building_Vectors.Vector;

   overriding procedure Save_Unit
     (Store : in out SQL_Type; Item : in out Unit_Record_Type);
   overriding function Get_Unit
     (Store : SQL_Type; Id : Id_Type) return Unit_Record_Type;
   overriding procedure Delete_Unit (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Unit_List
     (Store : SQL_Type) return Unit_Vectors.Vector;

   overriding procedure Save_Metertype
     (Store : in out SQL_Type; Item : in out Metertype_Record_Type);
   overriding function Get_Metertype
     (Store : SQL_Type; Id : Id_Type) return Metertype_Record_Type;
   overriding procedure Delete_Metertype (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Metertype_List
     (Store : SQL_Type) return Metertype_Vectors.Vector;

   overriding procedure Save_Building_Meter
     (Store : in out SQL_Type; Item : in out Building_Meter_Record_Type);
   overriding function Get_Building_Meter
     (Store : SQL_Type; Id : Id_Type) return Building_Meter_Record_Type;
   overriding procedure Delete_Building_Meter (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Building_Meter_List
     (Store : SQL_Type) return Building_Meter_Vectors.Vector;

   overriding procedure Save_Building_Meter_Reading
     (Store : in out SQL_Type; Item : in out Building_Meter_Reading_Record_Type);
   overriding function Get_Building_Meter_Reading
     (Store : SQL_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type;
   overriding procedure Delete_Building_Meter_Reading (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Building_Meter_Reading_List
     (Store : SQL_Type) return Building_Meter_Reading_Vectors.Vector;

   overriding procedure Save_Unit_Meter
     (Store : in out SQL_Type; Item : in out Unit_Meter_Record_Type);
   overriding function Get_Unit_Meter
     (Store : SQL_Type; Id : Id_Type) return Unit_Meter_Record_Type;
   overriding procedure Delete_Unit_Meter (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Unit_Meter_List
     (Store : SQL_Type) return Unit_Meter_Vectors.Vector;

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out SQL_Type; Item : in out Unit_Meter_Reading_Record_Type);
   overriding function Get_Unit_Meter_Reading
     (Store : SQL_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type;
   overriding procedure Delete_Unit_Meter_Reading (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Unit_Meter_Reading_List
     (Store : SQL_Type) return Unit_Meter_Reading_Vectors.Vector;

   overriding procedure Save_Invoice
     (Store : in out SQL_Type; Item : in out Invoice_Record_Type);
   overriding function Get_Invoice
     (Store : SQL_Type; Id : Id_Type) return Invoice_Record_Type;
   overriding procedure Delete_Invoice (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Invoice_List
     (Store : SQL_Type) return Invoice_Vectors.Vector;

   overriding procedure Save_Tenant
     (Store : in out SQL_Type; Item : in out Tenant_Record_Type);
   overriding function Get_Tenant
     (Store : SQL_Type; Id : Id_Type) return Tenant_Record_Type;
   overriding procedure Delete_Tenant (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Tenant_List
     (Store : SQL_Type) return Tenant_Vectors.Vector;

   overriding procedure Save_Lease
     (Store : in out SQL_Type; Item : in out Lease_Record_Type);
   overriding function Get_Lease
     (Store : SQL_Type; Id : Id_Type) return Lease_Record_Type;
   overriding procedure Delete_Lease (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Lease_List
     (Store : SQL_Type) return Lease_Vectors.Vector;

   overriding procedure Save_Rent
     (Store : in out SQL_Type; Item : in out Rent_Record_Type);
   overriding function Get_Rent
     (Store : SQL_Type; Id : Id_Type) return Rent_Record_Type;
   overriding procedure Delete_Rent (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Rent_List
     (Store : SQL_Type) return Rent_Vectors.Vector;

   overriding procedure Save_Payment
     (Store : in out SQL_Type; Item : in out Payment_Record_Type);
   overriding function Get_Payment
     (Store : SQL_Type; Id : Id_Type) return Payment_Record_Type;
   overriding procedure Delete_Payment (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Payment_List
     (Store : SQL_Type) return Payment_Vectors.Vector;

   overriding procedure Save_Deposit
     (Store : in out SQL_Type; Item : in out Deposit_Record_Type);
   overriding function Get_Deposit
     (Store : SQL_Type; Id : Id_Type) return Deposit_Record_Type;
   overriding procedure Delete_Deposit (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Deposit_List
     (Store : SQL_Type) return Deposit_Vectors.Vector;

   overriding procedure Save_Billing
     (Store : in out SQL_Type; Item : in out Billing_Record_Type);
   overriding function Get_Billing
     (Store : SQL_Type; Id : Id_Type) return Billing_Record_Type;
   overriding procedure Delete_Billing (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Billing_List
     (Store : SQL_Type) return Billing_Vectors.Vector;

private
   type SQL_Type is new Backend_Type with record
      DB : SQL_Drivers.Connection_Access := null;
   end record;
end IMO.Backend.SQL;
