with IMO.Types;

package IMO.Backend.Memory is
   type Memory_Type is new Backend_Type with private;

   overriding procedure Reset (Store : in out Memory_Type);
   overriding procedure Insert_Haus
     (Store : in out Memory_Type; Item : in out Haus_Data_Type);
   overriding procedure Update_Haus
     (Store : in out Memory_Type; Item : Haus_Data_Type);
   overriding function Get_Haus
     (Store : Memory_Type; Id : IMO.Types.Id_Type) return Haus_Data_Type;
   overriding procedure Delete_Haus
     (Store : in out Memory_Type; Id : IMO.Types.Id_Type);
   overriding function Get_Haeuser (Store : Memory_Type) return Haus_Vectors.Vector;

   overriding procedure Insert_Wohnung
     (Store : in out Memory_Type; Item : in out Wohnung_Data_Type);
   overriding procedure Update_Wohnung
     (Store : in out Memory_Type; Item : Wohnung_Data_Type);
   overriding function Get_Wohnung
     (Store : Memory_Type; Id : IMO.Types.Id_Type) return Wohnung_Data_Type;
   overriding procedure Delete_Wohnung
     (Store : in out Memory_Type; Id : IMO.Types.Id_Type);
   overriding function Get_Wohnungen
     (Store : Memory_Type; Haus_Id : IMO.Types.Id_Type) return Wohnung_Vectors.Vector;

private
   type Memory_Type is new Backend_Type with record
      Haeuser   : Haus_Vectors.Vector;
      Wohnungen : Wohnung_Vectors.Vector;
      Last_Id : IMO.Types.Id_Type := IMO.Types.No_Id;
   end record;
end IMO.Backend.Memory;
