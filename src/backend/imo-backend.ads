with IMO.Model.Properties; use IMO.Model.Properties;
with IMO.Model.Buildings; use IMO.Model.Buildings;
with IMO.Model.Units; use IMO.Model.Units;
with IMO.Model.Metertypes; use IMO.Model.Metertypes;
with IMO.Model.Building_Meters; use IMO.Model.Building_Meters;
with IMO.Model.Building_Meter_Readings; use IMO.Model.Building_Meter_Readings;
with IMO.Model.Unit_Meters; use IMO.Model.Unit_Meters;
with IMO.Model.Unit_Meter_Readings; use IMO.Model.Unit_Meter_Readings;
with IMO.Model.Invoices; use IMO.Model.Invoices;

private package IMO.Backend is
   type Backend_Type is limited interface;
   type Backend_Access is access all Backend_Type'Class;

   procedure Reset (Store : in out Backend_Type) is abstract;
   procedure Shutdown (Store : in out Backend_Type) is abstract;

   procedure Save_Property
     (Store : in out Backend_Type; Item : in out Property_Record_Type) is abstract;
   function Get_Property
     (Store : Backend_Type; Id : Id_Type) return Property_Record_Type is abstract;
   procedure Delete_Property
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Property_List
     (Store : Backend_Type) return Property_Vectors.Vector is abstract;

   procedure Save_Building
     (Store : in out Backend_Type; Item : in out Building_Record_Type) is abstract;
   function Get_Building
     (Store : Backend_Type; Id : Id_Type) return Building_Record_Type is abstract;
   procedure Delete_Building
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Building_List
     (Store : Backend_Type) return Building_Vectors.Vector is abstract;

   procedure Save_Unit
     (Store : in out Backend_Type; Item : in out Unit_Record_Type) is abstract;
   function Get_Unit
     (Store : Backend_Type; Id : Id_Type) return Unit_Record_Type is abstract;
   procedure Delete_Unit
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Unit_List
     (Store : Backend_Type) return Unit_Vectors.Vector is abstract;

   procedure Save_Metertype
     (Store : in out Backend_Type; Item : in out Metertype_Record_Type) is abstract;
   function Get_Metertype
     (Store : Backend_Type; Id : Id_Type) return Metertype_Record_Type is abstract;
   procedure Delete_Metertype
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Metertype_List
     (Store : Backend_Type) return Metertype_Vectors.Vector is abstract;

   procedure Save_Building_Meter
     (Store : in out Backend_Type; Item : in out Building_Meter_Record_Type) is abstract;
   function Get_Building_Meter
     (Store : Backend_Type; Id : Id_Type) return Building_Meter_Record_Type is abstract;
   procedure Delete_Building_Meter
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Building_Meter_List
     (Store : Backend_Type) return Building_Meter_Vectors.Vector is abstract;

   procedure Save_Building_Meter_Reading
     (Store : in out Backend_Type; Item : in out Building_Meter_Reading_Record_Type) is abstract;
   function Get_Building_Meter_Reading
     (Store : Backend_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type is abstract;
   procedure Delete_Building_Meter_Reading
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Building_Meter_Reading_List
     (Store : Backend_Type) return Building_Meter_Reading_Vectors.Vector is abstract;

   procedure Save_Unit_Meter
     (Store : in out Backend_Type; Item : in out Unit_Meter_Record_Type) is abstract;
   function Get_Unit_Meter
     (Store : Backend_Type; Id : Id_Type) return Unit_Meter_Record_Type is abstract;
   procedure Delete_Unit_Meter
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Unit_Meter_List
     (Store : Backend_Type) return Unit_Meter_Vectors.Vector is abstract;

   procedure Save_Unit_Meter_Reading
     (Store : in out Backend_Type; Item : in out Unit_Meter_Reading_Record_Type) is abstract;
   function Get_Unit_Meter_Reading
     (Store : Backend_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type is abstract;
   procedure Delete_Unit_Meter_Reading
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Unit_Meter_Reading_List
     (Store : Backend_Type) return Unit_Meter_Reading_Vectors.Vector is abstract;
   procedure Save_Invoice
     (Store : in out Backend_Type; Item : in out Invoice_Record_Type) is abstract;
   function Get_Invoice
     (Store : Backend_Type; Id : Id_Type) return Invoice_Record_Type is abstract;
   procedure Delete_Invoice
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Invoice_List
     (Store : Backend_Type) return Invoice_Vectors.Vector is abstract;
end IMO.Backend;
