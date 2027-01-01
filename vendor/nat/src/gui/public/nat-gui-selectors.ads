with NAT.GUI.Containers;
with NAT.GUI.Widgets;
package NAT.GUI.Selectors is
   type Selector_Type is new Widgets.Widget_Type with private;
   procedure Create (Item : in out Selector_Type;
                     Parent : in out Containers.Container_Type'Class)
     with Post => Item.Is_Alive;
   -- Items are plain UTF-8 strings in insertion order. Create and Clear
   -- leave the selector empty, with no selection.
   procedure Add_Item (Item : in out Selector_Type; Text : String);
   procedure Clear (Item : in out Selector_Type);
   -- Index 0 means no selection; valid item indices start at 1.
   -- An out-of-range index raises GUI_Error without changing the selection.
   procedure Set_Selected (Item : in out Selector_Type; Index : Natural);
   function Get_Selected (Item : Selector_Type) return Natural;
   -- Only user selection changes emit this deferred native event.
   procedure On_Change (Item : in out Selector_Type);
private
   type Selector_Type is new Widgets.Widget_Type with null record;
end NAT.GUI.Selectors;
