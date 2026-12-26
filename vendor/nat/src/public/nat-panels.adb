with NAT.Core.Lifetime;
with NAT.Backend;
package body NAT.Panels is
   procedure Create (Item : in out Panel_Type; Parent : in out Containers.Container_Type'Class;
                     Expand : Boolean := True) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Panel, Expand => Expand);
   end Create;
   procedure Set_Layout (Item : in out Panel_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2) is
   begin
      Core.Lifetime.Set_Layout (Item'Address, Mode, Padding, Spacing, Columns);
   end Set_Layout;
end NAT.Panels;
