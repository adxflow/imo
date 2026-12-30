with IMO.Model.Units; use IMO.Model.Units;

package IMO.Database.Unit is
   procedure Save (Item : in out Unit_Record_Type);
   function Get (Id : Id_Type) return Unit_Record_Type;
   procedure Delete (Id : Id_Type);
   function Get_List return Unit_Vectors.Vector;
end IMO.Database.Unit;
