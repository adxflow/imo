with NAT.Core.Lifetime;
with NAT.Backend;
with System;
with System.Address_To_Access_Conversions;

package body NAT.Tabs is
   package Targets is new System.Address_To_Access_Conversions (Tab_Bar_Type'Class);

   procedure Dispatch (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Change;
   end Dispatch;

   procedure Create (Item : in out Tab_Bar_Type;
                     Parent : in out Containers.Container_Type'Class) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Tab_Bar,
                            On_Click => Dispatch'Access);
   end Create;

   procedure Set_Selected (Item : in out Tab_Bar_Type; Index : Positive) is
   begin
      Core.Lifetime.Set_Selected (Item'Address, Index);
   end Set_Selected;

   function Get_Selected (Item : Tab_Bar_Type) return Natural is
   begin
      return Core.Lifetime.Get_Selected (Item'Address);
   end Get_Selected;

   procedure Create (Item : in out Tab_Type;
                     Parent : in out Tab_Bar_Type'Class; Text : String) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Tab, Text);
   end Create;

   procedure Set_Layout (Item : in out Tab_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2) is
   begin
      Core.Lifetime.Set_Layout (Item'Address, Mode, Padding, Spacing, Columns);
   end Set_Layout;
end NAT.Tabs;
