with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Leases; use IMO.Model.Leases;

package IMO.Core.Leases is
   procedure Save_Lease (Item : in out Lease_Record_Type);
   function Get_Lease (Id : Id_Type) return Lease_Record_Type;
   procedure Delete_Lease (Id : Id_Type);
   function Get_Lease_List return Lease_Vectors.Vector;
   function Get_Lease_List_From_Unit_Id (Unit_Id : Id_Type) return Lease_Vectors.Vector;
   function Get_Lease_List_From_Tenant_Id (Tenant_Id : Id_Type) return Lease_Vectors.Vector;
   procedure Require_Lease (Id : Id_Type);

   procedure Require_Date (Value : Time_Type);
   function Month_Start (Value : Time_Type) return Time_Type;
   function Covers_Month (Item : Lease_Record_Type; Month : Time_Type) return Boolean;
   function Covers_Period (Item : Lease_Record_Type; Start_Date, End_Date : Time_Type) return Boolean;

   function Get_Rent_Total (Id : Id_Type) return Amount_Type;
   function Get_Payment_Total (Id : Id_Type) return Amount_Type;
   function Get_Balance (Id : Id_Type) return Amount_Type;
   function Get_Deposit_Balance (Id : Id_Type) return Amount_Type;
end IMO.Core.Leases;
