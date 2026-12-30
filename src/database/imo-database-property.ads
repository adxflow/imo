with IMO.Model.Properties; use IMO.Model.Properties;

package IMO.Database.Property is
   procedure Save (Item : in out Property_Record_Type);
   function Get (Id : Id_Type) return Property_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Property_Vectors.Vector;
end IMO.Database.Property;
