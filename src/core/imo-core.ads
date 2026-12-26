with IMO.Backend;
with IMO.Model.Types; use IMO.Model.Types;
with IMO.Model.Haeuser; use IMO.Model.Haeuser;
with IMO.Model.Wohnungen; use IMO.Model.Wohnungen;

private package IMO.Core is
   procedure Initialize (Store : not null Backend.Backend_Access);
   procedure Shutdown;
   function Is_Initialized return Boolean;
   function Session return Session_Type;
   procedure Require_Session (Id : Session_Type);

   procedure Save_Haus (Item : in out Haus_Record_Type);
   function Get_Haus (Id : Id_Type) return Haus_Record_Type;
   procedure Delete_Haus (Id : Id_Type);
   function Get_Haus_List return Haus_Vectors.Vector;
   procedure Require_Haus (Id : Id_Type);

   procedure Save_Wohnung (Item : in out Wohnung_Record_Type);
   function Get_Wohnung (Id : Id_Type) return Wohnung_Record_Type;
   procedure Delete_Wohnung (Id : Id_Type);
   function Get_Wohnung_List return Wohnung_Vectors.Vector;
   function Get_Wohnung_List_From_Haus_Id
     (Haus_Id : Id_Type) return Wohnung_Vectors.Vector;
end IMO.Core;
