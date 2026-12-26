with NAT.Backend;
with NAT.Core.Lifetime;
with System;
with System.Address_To_Access_Conversions;

package body NAT.Menus is
   package Targets is new System.Address_To_Access_Conversions (Menu_Item_Type'Class);

   procedure Dispatch_Activate (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Activate;
   end Dispatch_Activate;

   procedure Create (Item : in out Menu_Bar_Type;
                     Parent : in out Windows.Window_Type'Class;
                     At_Top : Boolean := True) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Menu_Bar,
                            Expand => At_Top);
   end Create;

   procedure Create (Item : in out Menu_Type;
                     Parent : in out Menu_Bar_Type'Class; Text : String) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Menu, Text);
   end Create;

   procedure Create (Item : in out Menu_Item_Type;
                     Parent : in out Menu_Type'Class; Text : String) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Menu_Item, Text,
                            On_Activate => Dispatch_Activate'Access);
   end Create;

   procedure Add_Separator (Item : in out Menu_Type) is
   begin
      Core.Lifetime.Menu_Add_Separator (Item'Address);
   end Add_Separator;

   procedure On_Activate (Item : in out Menu_Item_Type) is
   begin
      null;
   end On_Activate;
end NAT.Menus;
