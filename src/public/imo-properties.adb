with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Properties;

package body IMO.Properties is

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

   overriding function Stored_Id (Item : Property_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Property_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Properties.Get_Property (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Property_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Properties.Save_Property (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Property_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Properties.Delete_Property (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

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
