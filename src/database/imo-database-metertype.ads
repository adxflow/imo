with IMO.Model.Metertypes; use IMO.Model.Metertypes;

package IMO.Database.Metertype is
   procedure Save (Item : in out Metertype_Record_Type);
   function Get (Id : Id_Type) return Metertype_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Metertype_Vectors.Vector;
end IMO.Database.Metertype;
