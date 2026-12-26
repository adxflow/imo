with NAT.Core.Lifetime;
with NAT.Backend;
package body NAT.Windows is
   procedure Create (Item : in out Window_Type; Parent : in out Application.Application_Type'Class; Text : String; Width, Height : Positive) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Window, Text, Width, Height);
   end Create;
end NAT.Windows;
