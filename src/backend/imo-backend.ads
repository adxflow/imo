with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Properties; use IMO.Model.Properties;
with IMO.Model.Buildings; use IMO.Model.Buildings;
with IMO.Model.Units; use IMO.Model.Units;

private package IMO.Backend is
   type Backend_Type is limited interface;
   type Backend_Access is access all Backend_Type'Class;

   procedure Reset (Store : in out Backend_Type) is abstract;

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
end IMO.Backend;
