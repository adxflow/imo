with Ada.Strings.Unbounded;
with IMO.Types;
with IMO.Properties;
with IMO.Buildings;
with IMO.Units;
with NAT.Windows;

package GUI.Main is
   procedure Run;

   function Confirm_Delete (Message : String) return Boolean;

   -- Shared frontend values used by the individual pages.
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
private
   Window : NAT.Windows.Window_Type;
end GUI.Main;
