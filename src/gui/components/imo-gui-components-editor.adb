with IMO.Types; use IMO.Types;
with Ada.Exceptions;
with NAT.GUI.Layout;
with NAT.GUI.Styles;
with IMO.GUI.Components.Dialog;
with IMO.GUI.Components.Style; use IMO.GUI.Components.Style;

package body IMO.GUI.Components.Editor is
   overriding procedure On_Click (Item : in out Action_Button) is
   begin
      if Item.Handler /= null then
         Item.Handler.all (Item.Action);
      end if;
   end On_Click;

   overriding procedure On_Click (Item : in out Copy_Button_Type) is
   begin
      if Item.Handler /= null then
         Item.Handler.all;
      end if;
   end On_Click;

   procedure Create (Item : in out Editor_Type; Parent : in out NAT.GUI.Panels.Panel_Type;
                     Title : String; Handler : not null Action_Handler;
                     On_Copy : Copy_Handler := null) is
   begin
      for Action in Action_Kind loop
         Item.Buttons (Action).Action := Action;
         Item.Buttons (Action).Handler := Handler;
      end loop;
      Item.Card.Create (Parent, Expand => False);
      Item.Card.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 8);
      Style_Card (Item.Card);
      Item.Top.Create (Item.Card, Expand => False);
      Item.Top.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Item.Heading.Create (Item.Top, Title);
      Style_Label (Item.Heading, Navy);
      Item.Heading.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Item.Spacer.Create (Item.Top);
      if On_Copy /= null then
         Item.Copy_Button.Handler := On_Copy;
         Item.Copy_Slot.Create (Item.Top, Expand => False);
         Item.Copy_Slot.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 0);
      end if;
      Item.Buttons (New_Item).Create (Item.Top, "+ Neu");

      Item.Fields.Create (Item.Card, Expand => False);
      Item.Fields.Set_Expansion (Horizontal => True, Vertical => False);
      Item.Fields.Set_Layout (NAT.GUI.Layout.Grid, Padding => 0, Spacing => 10, Columns => 2);

      Item.Actions.Create (Item.Card, Expand => False);
      Item.Actions.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
      Item.Buttons (Save_Item).Create (Item.Actions, "Speichern");
      Item.Buttons (Delete_Item).Create (Item.Actions, "Löschen");
      Item.Buttons (Save_Item).Set_Background ((41, 90, 130));
      Item.Buttons (Save_Item).Set_Foreground (White);
      Item.Buttons (Save_Item).Set_Font_Weight (NAT.GUI.Styles.Bold);
      Item.Buttons (Delete_Item).Set_Foreground ((153, 44, 44));
      Item.Status.Create (Item.Card);
      Style_Label (Item.Status, Muted);
   end Create;

   procedure Add_Field (Item : in out Editor_Type; Field : in out IMO.GUI.Components.Field.Entry_Field_Type;
                        Caption : String) is
   begin
      Field.Create (Item.Fields, Caption);
   end Add_Field;

   procedure Add_Selector (Item : in out Editor_Type;
                           Field : in out IMO.GUI.Components.Selector.Selector_Field_Type; Caption : String) is
   begin
      Field.Create (Item.Fields, Caption);
   end Add_Selector;

   procedure Add_Checkbox (Item : in out Editor_Type;
                           Field : in out NAT.GUI.Checkboxes.Checkbox_Type; Caption : String) is
   begin
      Field.Create (Item.Fields, Caption);
   end Add_Checkbox;

   procedure Set_Selected (Item : in out Editor_Type; Selected : Boolean) is
   begin
      if Item.Copy_Button.Handler = null then
         return;
      end if;
      if Selected then
         if not Item.Copy_Button.Is_Alive then
            Item.Copy_Button.Create (Item.Copy_Slot, "Kopieren");
            -- Dynamically added GTK widgets are not shown by Create.
            Item.Copy_Button.Show;
         end if;
      elsif Item.Copy_Button.Is_Alive then
         Item.Copy_Button.Destroy;
      end if;
   end Set_Selected;

   procedure Set_Title (Item : in out Editor_Type; Title : String) is
   begin
      Item.Heading.Set_Text (Title);
   end Set_Title;

   procedure Set_Status (Item : in out Editor_Type; Message : String) is
   begin
      Item.Status.Set_Text (Message);
   end Set_Status;

   procedure Execute
     (Item : in out Editor_Type; Action : Action_Kind;
      Id : Id_Type; Entity_Name : String;
      Reset_Form : not null access procedure;
      Save_Entity : not null access function return Boolean;
      Delete_Entity : not null access procedure;
      Refresh : not null access procedure) is
   begin
      case Action is
         when New_Item =>
            Reset_Form.all;
         when Save_Item =>
            if Save_Entity.all then
               Refresh.all;
               Item.Set_Status ("Gespeichert.");
            end if;
         when Delete_Item =>
            if Id = No_Id then
               Item.Set_Status ("Bitte einen Datensatz auswählen.");
               return;
            end if;
            if IMO.GUI.Components.Dialog.Confirm_Delete
              (Entity_Name & " #" & Image (Id) & " wirklich löschen?")
            then
               Delete_Entity.all;
               Refresh.all;
               Item.Set_Status ("Gelöscht.");
            end if;
      end case;
   exception
      when E : IMO.Data_Error | IMO.Not_Found | IMO.State_Error =>
         Item.Set_Status (Ada.Exceptions.Exception_Message (E));
      when Constraint_Error =>
         Item.Set_Status ("Bitte gültige Eingabewerte verwenden.");
   end Execute;
end IMO.GUI.Components.Editor;
