with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

private package IMO.Backend is
   type Backend_Type is limited interface;
   type Backend_Access is access all Backend_Type'Class;

   procedure Reset (Store : in out Backend_Type) is abstract;

   procedure Save_Haus
     (Store : in out Backend_Type; Item : in out Haus_Record_Type) is abstract;
   function Get_Haus
     (Store : Backend_Type; Id : Id_Type) return Haus_Record_Type is abstract;
   procedure Delete_Haus
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   function Get_Haeuser
     (Store : Backend_Type) return Haus_Vectors.Vector is abstract;

   procedure Save_Wohnung
     (Store : in out Backend_Type; Item : in out Wohnung_Record_Type) is abstract;
   function Get_Wohnung
     (Store : Backend_Type; Id : Id_Type) return Wohnung_Record_Type is abstract;
   procedure Delete_Wohnung
     (Store : in out Backend_Type; Id : Id_Type) is abstract;
   -- No_Id means all apartments; otherwise filter by Haus_Id.
   function Get_Wohnungen
     (Store : Backend_Type; Haus_Id : Id_Type) return Wohnung_Vectors.Vector is abstract;
end IMO.Backend;
