with NAT.Containers;
with NAT.Widgets;
with NAT.Styles;
package NAT.Labels is
   type Label_Type is new Widgets.Widget_Type with private;
   procedure Create (Item : in out Label_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := "") with Post => Item.Is_Alive;
   procedure Set_Text (Item : in out Label_Type; Text : String);
   function Get_Text (Item : Label_Type) return String;
   procedure Set_Text_Alignment (Item : in out Label_Type; Alignment : Styles.Text_Alignment_Type);
private
   type Label_Type is new Widgets.Widget_Type with null record;
end NAT.Labels;
