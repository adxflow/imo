with IMO.Model.Rents; use IMO.Model.Rents;

package IMO.Database.Rent is
   procedure Save (Item : in out Rent_Record_Type);
   function Get (Id : Id_Type) return Rent_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Rent_Vectors.Vector;
end IMO.Database.Rent;
