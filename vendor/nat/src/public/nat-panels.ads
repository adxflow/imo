with NAT.Layout;
with NAT.Containers;
package NAT.Panels is
   type Panel_Type is new Containers.Container_Type with private;
   --  Expand => False keeps the panel at natural size along a parent box axis.
   --  Grid layout is unaffected.
   procedure Create (Item : in out Panel_Type; Parent : in out Containers.Container_Type'Class;
                     Expand : Boolean := True) with Post => Item.Is_Alive;
   procedure Set_Layout (Item : in out Panel_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2);
private
   type Panel_Type is new Containers.Container_Type with null record;
end NAT.Panels;
