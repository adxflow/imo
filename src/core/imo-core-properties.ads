with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Properties; use IMO.Model.Properties;

package IMO.Core.Properties is
   procedure Save_Property (Item : in out Property_Record_Type);
   function Get_Property (Id : Id_Type) return Property_Record_Type;
   procedure Delete_Property (Id : Id_Type);
   function Get_Property_List return Property_Vectors.Vector;
   procedure Require_Property (Id : Id_Type);
end IMO.Core.Properties;
