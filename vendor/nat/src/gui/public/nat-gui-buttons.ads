with Ada.Streams;
with NAT.GUI.Containers;
with NAT.GUI.Widgets;
with NAT.GUI.Styles;
package NAT.GUI.Buttons is
   type Button_Type is new Widgets.Widget_Type with private;
   procedure Create (Item : in out Button_Type; Parent : in out Containers.Container_Type'Class; Text : String) with Post => Item.Is_Alive;
   procedure On_Click (Item : in out Button_Type);
   procedure Set_Text_Alignment (Item : in out Button_Type; Alignment : Styles.Text_Alignment_Type);
   -- Complete PNG bytes; an empty array removes the icon.
   -- The image is independent of the source buffer after return.
   procedure Set_Icon (Item : in out Button_Type; Data : Ada.Streams.Stream_Element_Array);
private
   type Button_Type is new Widgets.Widget_Type with null record;
end NAT.GUI.Buttons;
