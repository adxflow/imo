with NAT.GUI.Containers;
with NAT.GUI.Widgets;
package NAT.GUI.Entries is
   type Entry_Type is new Widgets.Widget_Type with private;
   procedure Create (Item : in out Entry_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := "") with Post => Item.Is_Alive;
   procedure Set_Text (Item : in out Entry_Type; Text : String);
   function Get_Text (Item : Entry_Type) return String;
   procedure On_Change (Item : in out Entry_Type);
private
   type Entry_Type is new Widgets.Widget_Type with null record;
end NAT.GUI.Entries;
