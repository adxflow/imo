with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core;

package body IMO.Haeuser is

   function Get_Id (Item : Haus_Record_Type) return Haus_Id_Type is (Item.Id);
   function Get_Name (Item : Haus_Record_Type) return String is (To_String (Item.Name));
   function Get_Strasse (Item : Haus_Record_Type) return String is (To_String (Item.Strasse));
   function Get_PLZ (Item : Haus_Record_Type) return String is (To_String (Item.PLZ));
   function Get_Ort (Item : Haus_Record_Type) return String is (To_String (Item.Ort));

   procedure Require_Bound (Item : Haus_Type) is
   begin
      if Item.State = Unbound then
         raise State_Error with "Haus is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Haus_Type) is
   begin
      if Item.State /= Unbound then
         raise State_Error with "Haus is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Haus_Type) is
   begin
      Require_Unbound (Item);
      Item.Session := Core.Session;
      Item.Data := (others => <>);
      Item.State := New_Object;
   end Create;

   procedure Open (Item : in out Haus_Type; Id : Haus_Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Get_Haus (Id);
      Item.Session := Session;
      Item.State := Existing;
   end Open;

   procedure Save (Item : in out Haus_Type) is
   begin
      Require_Bound (Item);
      Core.Save_Haus (Item.Data);
      Item.State := Existing;
   end Save;

   procedure Delete (Item : in out Haus_Type) is
   begin
      Require_Bound (Item);
      if Item.State /= Existing then
         raise State_Error with "Only a saved Haus can be deleted";
      end if;
      Core.Delete_Haus (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
      Item.State := Unbound;
   end Delete;

   function Get_Id (Item : Haus_Type) return Haus_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Haus_Type) return String is (Item.Data.Get_Name);
   function Get_Strasse (Item : Haus_Type) return String is (Item.Data.Get_Strasse);
   function Get_PLZ (Item : Haus_Type) return String is (Item.Data.Get_PLZ);
   function Get_Ort (Item : Haus_Type) return String is (Item.Data.Get_Ort);

   procedure Set_Name (Item : in out Haus_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Strasse (Item : in out Haus_Type; Value : String) is
   begin
      Item.Data.Strasse := To_Unbounded_String (Value);
   end Set_Strasse;

   procedure Set_PLZ (Item : in out Haus_Type; Value : String) is
   begin
      Item.Data.PLZ := To_Unbounded_String (Value);
   end Set_PLZ;

   procedure Set_Ort (Item : in out Haus_Type; Value : String) is
   begin
      Item.Data.Ort := To_Unbounded_String (Value);
   end Set_Ort;

   procedure Load (Item : in out Haus_List_Type) is
      Data : Haus_Vectors.Vector := Core.Get_Haus_List;
   begin
      Haus_Vectors.Move (Haus_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Haus_List_Type) return Natural is (Natural (Item.Length));
end IMO.Haeuser;
