with Ada.Strings.Unbounded;
with IMO.Types;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;
with NAT.Windows;

package IMO_GUI is
   procedure Run;

private
   -- The desktop shell owns the window; pages use it only for confirmation dialogs.
   Window : NAT.Windows.Window_Type;

   type Action_Kind is (New_Item, Save_Item, Delete_Item);

   function Text (Value : String) return Ada.Strings.Unbounded.Unbounded_String;
   function Image (Id : IMO.Types.Id_Type) return String;
   function Image (Value : Integer) return String;
   function Area_Image (Value : IMO.Units.Area_Type) return String;
   function Parse_Area (Value : String) return IMO.Units.Area_Type;
   function Property_Name (List : IMO.Properties.Property_List_Type;
                           Id : IMO.Types.Id_Type) return String;
   function Building_Name (List : IMO.Buildings.Building_List_Type;
                           Id : IMO.Types.Id_Type) return String;
end IMO_GUI;
