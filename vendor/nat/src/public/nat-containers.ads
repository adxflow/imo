with NAT.Widgets;
package NAT.Containers is
   type Container_Type is abstract new Widgets.Widget_Type with private;
private
   type Container_Type is abstract new Widgets.Widget_Type with null record;
end NAT.Containers;
