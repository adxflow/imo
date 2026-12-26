with NAT.Panels;
with IMO.Buildings;
with IMO.Types;

package GUI.Buildings is
   procedure Build (Parent : in out NAT.Panels.Panel_Type);
   procedure Refresh;

   function Building_Name (List : IMO.Buildings.Building_List_Type;
                           Id : IMO.Types.Id_Type) return String;
end GUI.Buildings;
