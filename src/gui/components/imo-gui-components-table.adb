package body IMO.GUI.Components.Table is
   overriding procedure On_Select (Item : in out Table_Type) is
   begin
      if Item.On_Row /= null then
         Item.On_Row.all;
      end if;
   end On_Select;

   overriding procedure On_Activate (Item : in out Table_Type) is
   begin
      Item.On_Select;
   end On_Activate;

   procedure Set_Handler (Item : in out Table_Type; Handler : Selection_Handler) is
   begin
      Item.On_Row := Handler;
   end Set_Handler;
end IMO.GUI.Components.Table;
