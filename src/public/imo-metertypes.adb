with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Metertypes;

package body IMO.Metertypes is

   procedure Require_Bound (Item : Metertype_Type) is
   begin
      if Item.Session = No_Session then
         raise State_Error with "Metertype is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Metertype_Type) is
   begin
      if Item.Session /= No_Session then
         raise State_Error with "Metertype is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Metertype_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := (others => <>);
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Metertype_Type; Id : Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Metertypes.Get_Metertype (Id);
      Item.Session := Session;
   end Open;

   procedure Save (Item : in out Metertype_Type) is
   begin
      Require_Bound (Item);
      Core.Metertypes.Save_Metertype (Item.Data);
   end Save;

   procedure Delete (Item : in out Metertype_Type) is
   begin
      Require_Bound (Item);
      if Item.Data.Id = No_Id then
         raise State_Error with "Only a saved Metertype can be deleted";
      end if;
      Core.Metertypes.Delete_Metertype (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
   end Delete;

   function Get_Id (Item : Metertype_Type) return Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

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
