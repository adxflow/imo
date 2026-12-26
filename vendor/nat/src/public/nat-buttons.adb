with NAT.Core.Lifetime;
with NAT.Backend;
with System;
with System.Address_To_Access_Conversions;
package body NAT.Buttons is
   package Targets is new System.Address_To_Access_Conversions (Button_Type'Class);
   procedure Dispatch (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Click;
   end Dispatch;

   procedure On_Click (Item : in out Button_Type) is
   begin
      null;
   end On_Click;

   procedure Create (Item : in out Button_Type; Parent : in out Containers.Container_Type'Class; Text : String) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Button, Text,
                            On_Click => Dispatch'Access);
   end Create;
end NAT.Buttons;
