with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Units; use IMO.Model.Units;

package IMO.Core.Units is
   procedure Save_Unit (Item : in out Unit_Record_Type);
   function Get_Unit (Id : Id_Type) return Unit_Record_Type;
   procedure Delete_Unit (Id : Id_Type);
   function Get_Unit_List return Unit_Vectors.Vector;
   function Get_Unit_List_From_Building_Id
     (Building_Id : Id_Type) return Unit_Vectors.Vector;
   procedure Require_Unit (Id : Id_Type);
end IMO.Core.Units;
