with NAT.Panels;
with IMO.Units;

package GUI.Units is
   procedure Build (Parent : in out NAT.Panels.Panel_Type);
   procedure Refresh;

   function Area_Image (Value : IMO.Units.Area_Type) return String;
   function Parse_Area (Value : String) return IMO.Units.Area_Type;
end GUI.Units;
