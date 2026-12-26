with NAT.Core.Lifetime;
with NAT.Backend;
with System;
with System.Address_To_Access_Conversions;
package body NAT.Selectors is
   package Targets is new System.Address_To_Access_Conversions (Selector_Type'Class);
   procedure Dispatch (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Change;
   end Dispatch;
   procedure On_Change (Item : in out Selector_Type) is
   begin
      null;
   end On_Change;
   procedure Create (Item : in out Selector_Type;
                     Parent : in out Containers.Container_Type'Class) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Selector,
                            On_Click => Dispatch'Access);
   end Create;
   procedure Add_Item (Item : in out Selector_Type; Text : String) is
   begin
      Core.Lifetime.Add_Item (Item'Address, Text);
   end Add_Item;
   procedure Clear (Item : in out Selector_Type) is
   begin
      Core.Lifetime.Clear_Items (Item'Address);
   end Clear;
   procedure Set_Selected (Item : in out Selector_Type; Index : Natural) is
   begin
      Core.Lifetime.Set_Selected (Item'Address, Index);
   end Set_Selected;
   function Get_Selected (Item : Selector_Type) return Natural is
   begin
      return Core.Lifetime.Get_Selected (Item'Address);
   end Get_Selected;
end NAT.Selectors;
