with IMO.Backend;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Properties; use IMO.Model.Properties;
with IMO.Model.Buildings; use IMO.Model.Buildings;
with IMO.Model.Units; use IMO.Model.Units;

private package IMO.Core is
   procedure Initialize (Store : not null Backend.Backend_Access);
   procedure Shutdown;
   function Is_Initialized return Boolean;
   function Session return Session_Type;
   procedure Require_Session (Id : Session_Type);

   procedure Save_Property (Item : in out Property_Record_Type);
   function Get_Property (Id : Id_Type) return Property_Record_Type;
   procedure Delete_Property (Id : Id_Type);
   function Get_Property_List return Property_Vectors.Vector;
   procedure Require_Property (Id : Id_Type);

   procedure Save_Building (Item : in out Building_Record_Type);
   function Get_Building (Id : Id_Type) return Building_Record_Type;
   procedure Delete_Building (Id : Id_Type);
   function Get_Building_List return Building_Vectors.Vector;
   procedure Require_Building (Id : Id_Type);
   function Get_Building_List_From_Property_Id
     (Property_Id : Id_Type) return Building_Vectors.Vector;

   procedure Save_Unit (Item : in out Unit_Record_Type);
   function Get_Unit (Id : Id_Type) return Unit_Record_Type;
   procedure Delete_Unit (Id : Id_Type);
   function Get_Unit_List return Unit_Vectors.Vector;
   function Get_Unit_List_From_Building_Id
     (Building_Id : Id_Type) return Unit_Vectors.Vector;
end IMO.Core;
