with NAT.Panels;
with IMO.Properties;
with IMO.Types;

package GUI.Properties is
   procedure Build (Parent : in out NAT.Panels.Panel_Type);
   procedure Refresh;

   function Property_Name (List : IMO.Properties.Property_List_Type;
                           Id : IMO.Types.Id_Type) return String;
end GUI.Properties;
