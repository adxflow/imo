with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Haeuser;
with IMO.Core;

package body IMO.Wohnungen is

   function Get_Id (Item : Wohnung_Record_Type) return Wohnung_Id_Type is (Item.Id);
   function Get_Haus_Id (Item : Wohnung_Record_Type) return Haeuser.Haus_Id_Type is (Item.Haus_Id);
   function Get_Name (Item : Wohnung_Record_Type) return String is (To_String (Item.Name));
   function Get_Flaeche (Item : Wohnung_Record_Type) return Flaeche_Type is (Item.Flaeche);

   procedure Require_Bound (Item : Wohnung_Type) is
   begin
      if Item.State = Unbound then
         raise State_Error with "Wohnung is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Wohnung_Type) is
   begin
      if Item.State /= Unbound then
         raise State_Error with "Wohnung is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Wohnung_Type; Haus : Haeuser.Haus_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      declare
         Haus_Id : constant Haeuser.Haus_Id_Type := Haus.Get_Id;
      begin
         Core.Require_Haus (Haus_Id);
         Item.Data := (Haus_Id => Haus_Id, others => <>);
      end;
      Item.Session := Session;
      Item.State := New_Object;
   end Create;

   procedure Open (Item : in out Wohnung_Type; Id : Wohnung_Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Get_Wohnung (Id);
      Item.Session := Session;
      Item.State := Existing;
   end Open;

   procedure Save (Item : in out Wohnung_Type) is
   begin
      Require_Bound (Item);
      Core.Save_Wohnung (Item.Data);
      Item.State := Existing;
   end Save;

   procedure Delete (Item : in out Wohnung_Type) is
   begin
      Require_Bound (Item);
      if Item.State /= Existing then
         raise State_Error with "Only a saved Wohnung can be deleted";
      end if;
      Core.Delete_Wohnung (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
      Item.State := Unbound;
   end Delete;

   function Get_Id (Item : Wohnung_Type) return Wohnung_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Haus_Id (Item : Wohnung_Type) return Haeuser.Haus_Id_Type is
     (Item.Data.Get_Haus_Id);
   function Get_Name (Item : Wohnung_Type) return String is (Item.Data.Get_Name);
   function Get_Flaeche (Item : Wohnung_Type) return Flaeche_Type is (Item.Data.Get_Flaeche);

   procedure Set_Name (Item : in out Wohnung_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Flaeche (Item : in out Wohnung_Type; Value : Flaeche_Type) is
   begin
      Item.Data.Flaeche := Value;
   end Set_Flaeche;

   procedure Load (Item : in out Wohnung_List_Type) is
      Data : Wohnung_Vectors.Vector := Core.Get_Wohnung_List;
   begin
      Wohnung_Vectors.Move (Wohnung_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Haus
     (Item : in out Wohnung_List_Type; Haus_Id : Haeuser.Haus_Id_Type)
   is
      Data : Wohnung_Vectors.Vector := Core.Get_Wohnung_List_From_Haus_Id (Haus_Id);
   begin
      Wohnung_Vectors.Move (Wohnung_Vectors.Vector (Item), Data);
   end Load_For_Haus;

   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Type) is
   begin
      Load_For_Haus (Item, Haus.Get_Id);
   end Load;

   procedure Load (Item : in out Wohnung_List_Type; Haus : Haeuser.Haus_Record_Type) is
   begin
      Load_For_Haus (Item, Haus.Get_Id);
   end Load;

   function Count (Item : Wohnung_List_Type) return Natural is (Natural (Item.Length));
end IMO.Wohnungen;
