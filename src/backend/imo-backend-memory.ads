with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Haeuser; use IMO.Model.Haeuser;
with IMO.Model.Wohnungen; use IMO.Model.Wohnungen;

package IMO.Backend.Memory is
   type Memory_Type is new Backend_Type with private;

   overriding procedure Reset (Store : in out Memory_Type);

   overriding procedure Save_Haus
     (Store : in out Memory_Type; Item : in out Haus_Record_Type);
   overriding function Get_Haus
     (Store : Memory_Type; Id : Id_Type) return Haus_Record_Type;
   overriding procedure Delete_Haus (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Haus_List (Store : Memory_Type) return Haus_Vectors.Vector;

   overriding procedure Save_Wohnung
     (Store : in out Memory_Type; Item : in out Wohnung_Record_Type);
   overriding function Get_Wohnung
     (Store : Memory_Type; Id : Id_Type) return Wohnung_Record_Type;
   overriding procedure Delete_Wohnung (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Wohnung_List
     (Store : Memory_Type) return Wohnung_Vectors.Vector;

private
   type Memory_Type is new Backend_Type with record
      Haeuser   : Haus_Vectors.Vector;
      Wohnungen : Wohnung_Vectors.Vector;
      Last_Id   : Id_Type := No_Id;
   end record;
end IMO.Backend.Memory;
