with IMO.GUI.Components.Style;

package body IMO.GUI.Components.Field is
   use Ada.Strings.Unbounded;

   procedure Create (Item : in out Entry_Field_Type;
                     Parent : in out NAT.GUI.Panels.Panel_Type; Caption : String) is
   begin
      IMO.GUI.Components.Style.Add_Field (Parent, Item.Panel, Item.Label, Item.Input, Caption);
      Item.Caption := To_Unbounded_String (Caption);
      Item.Invalid := False;
   end Create;

   procedure Set_Text (Item : in out Entry_Field_Type; Value : String) is
   begin
      Item.Input.Set_Text (Value);
   end Set_Text;

   function Get_Text (Item : Entry_Field_Type) return String is
     (Item.Input.Get_Text);

   procedure Set_Error (Item : in out Entry_Field_Type; Message : String) is
   begin
      IMO.GUI.Components.Style.Set_Field_Message (Item.Label, To_String (Item.Caption), Message);
      Item.Invalid := True;
   end Set_Error;

   procedure Clear_Error (Item : in out Entry_Field_Type) is
   begin
      IMO.GUI.Components.Style.Set_Field_Message (Item.Label, To_String (Item.Caption));
      Item.Invalid := False;
   end Clear_Error;

   function Has_Error (Item : Entry_Field_Type) return Boolean is (Item.Invalid);
end IMO.GUI.Components.Field;
