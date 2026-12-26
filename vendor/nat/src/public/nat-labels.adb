with NAT.Core.Lifetime;
with NAT.Backend;
package body NAT.Labels is
   procedure Create (Item : in out Label_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := "") is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Label, Text);
   end Create;
   procedure Set_Text (Item : in out Label_Type; Text : String) is
   begin
      Core.Lifetime.Set_Text (Item'Address, Text);
   end Set_Text;
   function Get_Text (Item : Label_Type) return String is
   begin
      return Core.Lifetime.Get_Text (Item'Address);
   end Get_Text;
end NAT.Labels;
