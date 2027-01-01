with NAT.GUI.Panels;
private with NAT.GUI.Selectors;
private with IMO.GUI.Components.Table;

package IMO.GUI.Rents is
   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type);
   procedure Refresh;

private
   type Filter_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Filter_Type);

   Lease_Filter, Year_Filter : Filter_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor_Id : Id_Type := No_Id;
end IMO.GUI.Rents;
