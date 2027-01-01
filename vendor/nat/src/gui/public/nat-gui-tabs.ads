with NAT.GUI.Widgets;
with NAT.GUI.Containers;
with NAT.GUI.Layout;

package NAT.GUI.Tabs is
   type Tab_Bar_Type is new Widgets.Widget_Type with private;
   type Tab_Type is new Containers.Container_Type with private;

   procedure Create (Item : in out Tab_Bar_Type;
                     Parent : in out Containers.Container_Type'Class)
     with Post => Item.Is_Alive;

   procedure Set_Selected (Item : in out Tab_Bar_Type; Index : Positive);
   function Get_Selected (Item : Tab_Bar_Type) return Natural;
   procedure On_Change (Item : in out Tab_Bar_Type) is null;

   procedure Create (Item : in out Tab_Type;
                     Parent : in out Tab_Bar_Type'Class; Text : String)
     with Post => Item.Is_Alive;

   procedure Set_Layout (Item : in out Tab_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2);
private
   type Tab_Bar_Type is new Widgets.Widget_Type with null record;
   type Tab_Type is new Containers.Container_Type with null record;
end NAT.GUI.Tabs;
