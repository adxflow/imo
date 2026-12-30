with GUI.Icon.Building;
with GUI.Icon.Calculator;
with GUI.Icon.Chart_No_Axes_Column;
with GUI.Icon.Clipboard_List;
with GUI.Icon.Coins;
with GUI.Icon.File_Check;
with GUI.Icon.File_Text;
with GUI.Icon.Meter;
with GUI.Icon.House;
with GUI.Icon.Layout_Dashboard;
with GUI.Icon.List;
with GUI.Icon.Receipt;
with GUI.Icon.Users;
with GUI.Icon.Wallet;

package body GUI.Icon is
   function Get_Icon (Name : String) return Ada.Streams.Stream_Element_Array is
   begin
      if Name = "building" then
         return Building.PNG;
      elsif Name = "calculator" then
         return Calculator.PNG;
      elsif Name = "chart-no-axes-column" then
         return Chart_No_Axes_Column.PNG;
      elsif Name = "clipboard-list" then
         return Clipboard_List.PNG;
      elsif Name = "coins" then
         return Coins.PNG;
      elsif Name = "file-check" then
         return File_Check.PNG;
      elsif Name = "file-text" then
         return File_Text.PNG;
      elsif Name = "meter" or else Name = "gauge" then
         return Meter.PNG;
      elsif Name = "house" then
         return House.PNG;
      elsif Name = "layout-dashboard" then
         return Layout_Dashboard.PNG;
      elsif Name = "list" then
         return List.PNG;
      elsif Name = "receipt" then
         return Receipt.PNG;
      elsif Name = "users" then
         return Users.PNG;
      elsif Name = "wallet" then
         return Wallet.PNG;
      else
         raise Constraint_Error with "Unknown icon: " & Name;
      end if;
   end Get_Icon;
end GUI.Icon;
