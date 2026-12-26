with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Properties;

package body IMO.Properties is

   procedure Require_Bound (Item : Property_Type) is
   begin
      if Item.Session = No_Session then
         raise State_Error with "Property is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Property_Type) is
   begin
      if Item.Session /= No_Session then
         raise State_Error with "Property is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Property_Type) is
   begin
      Require_Unbound (Item);
      declare
         Session : constant Session_Type := Core.Session;
      begin
         Item.Data := (others => <>);
         Item.Session := Session;
      end;
   end Create;

   procedure Open (Item : in out Property_Type; Id : Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Properties.Get_Property (Id);
      Item.Session := Session;
   end Open;

   procedure Save (Item : in out Property_Type) is
   begin
      Require_Bound (Item);
      Core.Properties.Save_Property (Item.Data);
   end Save;

   procedure Delete (Item : in out Property_Type) is
   begin
      Require_Bound (Item);
      if Item.Data.Id = No_Id then
         raise State_Error with "Only a saved Property can be deleted";
      end if;
      Core.Properties.Delete_Property (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
   end Delete;

   function Get_State (Item : Property_Type) return State_Type is
   begin
      if Item.Session = No_Session then
         return Unbound;
      end if;
      Core.Require_Session (Item.Session);
      if Item.Data.Id = No_Id then
         return New_Object;
      else
         return Existing;
      end if;
   end Get_State;

   function Get_Id (Item : Property_Type) return Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Name (Item : Property_Type) return String is (To_String (Item.Data.Name));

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
