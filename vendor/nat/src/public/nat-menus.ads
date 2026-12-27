with NAT.Widgets;
with NAT.Windows;

package NAT.Menus is
   type Menu_Bar_Type is new Widgets.Widget_Type with private;
   type Menu_Type is new Widgets.Widget_Type with private;
   type Menu_Item_Type is new Widgets.Widget_Type with private;

   -- One native menu bar per window. At_Top => False appends the bar at
   -- the current content position on GTK and wxGTK3; other ports may retain
   -- the frame-owned native menu bar.
   procedure Create (Item : in out Menu_Bar_Type;
                     Parent : in out Windows.Window_Type'Class;
                     At_Top : Boolean := True)
     with Post => Item.Is_Alive;
   procedure Create (Item : in out Menu_Type;
                     Parent : in out Menu_Bar_Type'Class; Text : String)
     with Post => Item.Is_Alive;
   procedure Create (Item : in out Menu_Item_Type;
                     Parent : in out Menu_Type'Class; Text : String)
     with Post => Item.Is_Alive;
   -- Separators are owned by the menu.
   procedure Add_Separator (Item : in out Menu_Type);
   -- User activation by mouse or keyboard.
   procedure On_Activate (Item : in out Menu_Item_Type);
private
   type Menu_Bar_Type is new Widgets.Widget_Type with null record;
   type Menu_Type is new Widgets.Widget_Type with null record;
   type Menu_Item_Type is new Widgets.Widget_Type with null record;
end NAT.Menus;
