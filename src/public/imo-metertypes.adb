with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Metertypes;

package body IMO.Metertypes is

   procedure Create (Item : in out Metertype_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := (others => <>);
      Item.Session := Session;
   end Create;

   overriding function Stored_Id (Item : Metertype_Type; Key : Lifecycle_Key) return Id_Type is
      pragma Unreferenced (Key);
   begin
      return Item.Data.Id;
   end Stored_Id;

   overriding procedure Do_Open (Item : in out Metertype_Type; Id : Id_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Item.Data := Core.Metertypes.Get_Metertype (Id);
   end Do_Open;

   overriding procedure Do_Save (Item : in out Metertype_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Metertypes.Save_Metertype (Item.Data);
   end Do_Save;

   overriding procedure Do_Delete (Item : in out Metertype_Type; Key : Lifecycle_Key) is
      pragma Unreferenced (Key);
   begin
      Core.Metertypes.Delete_Metertype (Item.Data.Id);
      Item.Data := (others => <>);
   end Do_Delete;

   function Get_Name (Item : Metertype_Type) return String is
     (To_String (Item.Data.Name));

   procedure Set_Name (Item : in out Metertype_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;
   function Get_Unit (Item : Metertype_Type) return String is
     (To_String (Item.Data.Unit));

   procedure Set_Unit (Item : in out Metertype_Type; Value : String) is
   begin
      Item.Data.Unit := To_Unbounded_String (Value);
   end Set_Unit;

   procedure Load (Item : in out Metertype_List_Type) is
      Data : Metertype_Vectors.Vector := Core.Metertypes.Get_Metertype_List;
   begin
      Metertype_Vectors.Move (Metertype_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Metertype_List_Type) return Natural is (Natural (Item.Length));
end IMO.Metertypes;
