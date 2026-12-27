with NAT.Core.Lifetime;
with NAT.Backend;
package body NAT.Windows is
   procedure Create (Item : in out Window_Type; Parent : in out Application.Application_Type'Class; Text : String; Width, Height : Positive) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Window, Text, Width, Height);
   end Create;
   procedure Begin_Update (Item : in out Window_Type) is
   begin
      Core.Lifetime.Begin_Update (Item'Address);
   end Begin_Update;

   procedure End_Update (Item : in out Window_Type) is
   begin
      Core.Lifetime.End_Update (Item'Address);
   end End_Update;
end NAT.Windows;
