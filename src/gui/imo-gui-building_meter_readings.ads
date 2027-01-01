with NAT.GUI.Panels;
private with NAT.GUI.Selectors;
private with IMO.GUI.Components.Table;
private with IMO.GUI.Components.Field;
private with IMO.GUI.Components.Selector;

package IMO.GUI.Building_Meter_Readings is
   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type);
   procedure Refresh;

private
   type Filter_Type is new NAT.GUI.Selectors.Selector_Type with null record;
   overriding procedure On_Change (Item : in out Filter_Type);

   Meter_Filter, Year_Filter : Filter_Type;
   Table : IMO.GUI.Components.Table.Table_Type;
   Meter_Field : IMO.GUI.Components.Selector.Selector_Field_Type;
   Date_Field, Value_Field : IMO.GUI.Components.Field.Entry_Field_Type;
   Editor_Id : Id_Type := No_Id;

   function Save_Entity return Boolean;
end IMO.GUI.Building_Meter_Readings;
