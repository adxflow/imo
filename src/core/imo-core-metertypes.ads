with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Metertypes; use IMO.Model.Metertypes;

package IMO.Core.Metertypes is
   procedure Save_Metertype (Item : in out Metertype_Record_Type);
   function Get_Metertype (Id : Id_Type) return Metertype_Record_Type;
   procedure Delete_Metertype (Id : Id_Type);
   function Get_Metertype_List return Metertype_Vectors.Vector;
   procedure Require_Metertype (Id : Id_Type);
end IMO.Core.Metertypes;
