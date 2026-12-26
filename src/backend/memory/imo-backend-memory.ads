with IMO.Types;

package IMO.Backend.Memory is
   type Memory_Type is new Backend_Type with private;

   overriding procedure Reset (Store : in out Memory_Type);
   overriding procedure Insert_Haus
     (Store : in out Memory_Type; Item : in out Haus_Data_Type);
   overriding procedure Update_Haus
     (Store : in out Memory_Type; Item : Haus_Data_Type);
   overriding function Get_Haus
     (Store : Memory_Type; Id : IMO.Types.Haus_Id_Type) return Haus_Data_Type;
   overriding procedure Delete_Haus
     (Store : in out Memory_Type; Id : IMO.Types.Haus_Id_Type);
   overriding function Get_Haeuser (Store : Memory_Type) return Haus_Vectors.Vector;

private
   type Memory_Type is new Backend_Type with record
      Haeuser : Haus_Vectors.Vector;
      Last_Id : IMO.Types.Haus_Id_Type := IMO.Types.No_Haus;
   end record;
end IMO.Backend.Memory;
