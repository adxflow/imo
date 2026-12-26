with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Buildings; use IMO.Model.Buildings;

package IMO.Core.Buildings is
   procedure Save_Building (Item : in out Building_Record_Type);
   function Get_Building (Id : Id_Type) return Building_Record_Type;
   procedure Delete_Building (Id : Id_Type);
   function Get_Building_List return Building_Vectors.Vector;
   procedure Require_Building (Id : Id_Type);
   function Get_Building_List_From_Property_Id
     (Property_Id : Id_Type) return Building_Vectors.Vector;
end IMO.Core.Buildings;
