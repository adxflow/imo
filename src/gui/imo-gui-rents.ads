with NAT.Panels;
private with NAT.Selectors;
private with IMO.GUI.Components.Table;

package IMO.GUI.Rents is
   procedure Build (Parent : in out NAT.Panels.Panel_Type);
   procedure Refresh;

private
   type Lease_Filter_Type is new NAT.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Lease_Filter_Type);

   Lease_Filter : Lease_Filter_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Editor_Id : Id_Type := No_Id;
end IMO.GUI.Rents;
