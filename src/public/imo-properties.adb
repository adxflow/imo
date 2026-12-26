with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Properties;

package body IMO.Properties is

   procedure Require_Bound (Item : Property_Type) is
   begin
      if Item.State = Unbound then
         raise State_Error with "Property is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Property_Type) is
   begin
      if Item.State /= Unbound then
         raise State_Error with "Property is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Property_Type) is
   begin
      Require_Unbound (Item);
      Item.Session := Core.Session;
      Item.Data := (others => <>);
      Item.State := New_Object;
   end Create;

   procedure Open (Item : in out Property_Type; Id : Property_Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Properties.Get_Property (Id);
      Item.Session := Session;
      Item.State := Existing;
   end Open;

   procedure Save (Item : in out Property_Type) is
   begin
      Require_Bound (Item);
      Core.Properties.Save_Property (Item.Data);
      Item.State := Existing;
   end Save;

   procedure Delete (Item : in out Property_Type) is
   begin
      Require_Bound (Item);
      if Item.State /= Existing then
         raise State_Error with "Only a saved Property can be deleted";
      end if;
      Core.Properties.Delete_Property (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
      Item.State := Unbound;
   end Delete;

   function Get_Id (Item : Property_Type) return Property_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Property_Type) return String is (Item.Data.Get_Name);

   procedure Set_Name (Item : in out Property_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Load (Item : in out Property_List_Type) is
      Data : Property_Vectors.Vector := Core.Properties.Get_Property_List;
   begin
      Property_Vectors.Move (Property_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Property_List_Type) return Natural is (Natural (Item.Length));
end IMO.Properties;
