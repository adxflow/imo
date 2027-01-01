with NAT.GUI.Layout;
with NAT.GUI.Containers;
package NAT.GUI.Panels is
   type Panel_Type is new Containers.Container_Type with private;
   -- Expand controls growth along a parent box layout's axis.
   procedure Create (Item : in out Panel_Type; Parent : in out Containers.Container_Type'Class;
                     Expand : Boolean := True) with Post => Item.Is_Alive;
   procedure Set_Layout (Item : in out Panel_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2);
private
   type Panel_Type is new Containers.Container_Type with null record;
end NAT.GUI.Panels;
