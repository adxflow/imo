with IMO.Model.Buildings; use IMO.Model.Buildings;

package IMO.Database.Building is
   procedure Save (Item : in out Building_Record_Type);
   function Get (Id : Id_Type) return Building_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Building_Vectors.Vector;
end IMO.Database.Building;
