with NAT.Core.Lifetime;
with NAT.Backend;
with System;
with System.Address_To_Access_Conversions;
package body NAT.Checkboxes is
   package Targets is new System.Address_To_Access_Conversions (Checkbox_Type'Class);
   procedure Dispatch (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Change;
   end Dispatch;
   procedure On_Change (Item : in out Checkbox_Type) is
   begin
      null;
   end On_Change;
   procedure Create (Item : in out Checkbox_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := ""; Checked : Boolean := False) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Checkbox,
                            Text, Width => Boolean'Pos (Checked), On_Click => Dispatch'Access);
   end Create;
   procedure Set_Checked (Item : in out Checkbox_Type; Checked : Boolean) is
   begin
      Core.Lifetime.Set_Checked (Item'Address, Checked);
   end Set_Checked;
   function Is_Checked (Item : Checkbox_Type) return Boolean is
   begin
      return Core.Lifetime.Is_Checked (Item'Address);
   end Is_Checked;
end NAT.Checkboxes;
