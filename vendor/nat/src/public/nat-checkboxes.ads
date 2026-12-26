with NAT.Containers;
with NAT.Widgets;
package NAT.Checkboxes is
   type Checkbox_Type is new Widgets.Widget_Type with private;
   procedure Create (Item : in out Checkbox_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := ""; Checked : Boolean := False)
     with Post => Item.Is_Alive;
   procedure Set_Checked (Item : in out Checkbox_Type; Checked : Boolean);
   function Is_Checked (Item : Checkbox_Type) return Boolean;
   procedure On_Change (Item : in out Checkbox_Type);
private
   type Checkbox_Type is new Widgets.Widget_Type with null record;
end NAT.Checkboxes;
