with IMO.Backend;
with IMO.Types;

private package IMO.Core is
   subtype Haus_Data_Type is Backend.Haus_Data_Type;
   package Haus_Vectors renames Backend.Haus_Vectors;
   subtype Wohnung_Data_Type is Backend.Wohnung_Data_Type;
   package Wohnung_Vectors renames Backend.Wohnung_Vectors;

   type Session_Type is new Long_Long_Integer range 0 .. Long_Long_Integer'Last;
   No_Session : constant Session_Type := 0;
   type Revision_Type is new Long_Long_Integer range 0 .. Long_Long_Integer'Last;

   procedure Initialize (Store : not null Backend.Backend_Access);
   procedure Shutdown;
   function Is_Initialized return Boolean;
   function Session return Session_Type;
   procedure Require_Session (Id : Session_Type);
   function Next_Revision return Revision_Type;

   procedure Insert_Haus (Item : in out Haus_Data_Type);
   procedure Update_Haus (Item : Haus_Data_Type);
   function Get_Haus (Id : Types.Id_Type) return Haus_Data_Type;
   procedure Delete_Haus (Id : Types.Id_Type);
   function Get_Haeuser return Haus_Vectors.Vector;
   procedure Require_Haus (Id : Types.Id_Type);
   procedure Insert_Wohnung (Item : in out Wohnung_Data_Type);
   procedure Update_Wohnung (Item : Wohnung_Data_Type);
   function Get_Wohnung (Id : Types.Id_Type) return Wohnung_Data_Type;
   procedure Delete_Wohnung (Id : Types.Id_Type);
   function Get_Wohnungen return Wohnung_Vectors.Vector;
   function Get_Wohnungen (Haus_Id : Types.Id_Type) return Wohnung_Vectors.Vector;
end IMO.Core;
