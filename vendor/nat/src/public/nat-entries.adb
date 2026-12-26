with NAT.Core.Lifetime;
with NAT.Backend;
with System;
with System.Address_To_Access_Conversions;
package body NAT.Entries is
   package Targets is new System.Address_To_Access_Conversions (Entry_Type'Class);
   procedure Dispatch (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Change;
   end Dispatch;
   procedure On_Change (Item : in out Entry_Type) is
   begin
      null;
   end On_Change;
   procedure Create (Item : in out Entry_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := "") is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Text_Entry, Text, On_Click => Dispatch'Access);
   end Create;
   procedure Set_Text (Item : in out Entry_Type; Text : String) is
   begin
      Core.Lifetime.Set_Text (Item'Address, Text);
   end Set_Text;
   function Get_Text (Item : Entry_Type) return String is
   begin
      return Core.Lifetime.Get_Text (Item'Address);
   end Get_Text;
end NAT.Entries;
