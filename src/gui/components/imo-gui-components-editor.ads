with NAT.GUI.Buttons;
with NAT.GUI.Checkboxes;
with NAT.GUI.Labels;
with NAT.GUI.Panels;
with IMO.GUI.Components.Field;
with IMO.GUI.Components.Selector;
with IMO.GUI.Components.Utils; use IMO.GUI.Components.Utils;

package IMO.GUI.Components.Editor is
   type Action_Handler is access procedure (Action : Action_Kind);
   type Copy_Handler is access procedure;
   type Editor_Type is tagged limited private;

   procedure Create (Item : in out Editor_Type; Parent : in out NAT.GUI.Panels.Panel_Type;
                     Title : String; Handler : not null Action_Handler;
                     On_Copy : Copy_Handler := null);
   procedure Add_Field (Item : in out Editor_Type; Field : in out IMO.GUI.Components.Field.Entry_Field_Type;
                        Caption : String);
   procedure Add_Selector (Item : in out Editor_Type;
                           Field : in out IMO.GUI.Components.Selector.Selector_Field_Type; Caption : String);
   procedure Add_Checkbox (Item : in out Editor_Type;
                           Field : in out NAT.GUI.Checkboxes.Checkbox_Type; Caption : String);
   procedure Set_Selected (Item : in out Editor_Type; Selected : Boolean);
   procedure Set_Title (Item : in out Editor_Type; Title : String);
   procedure Set_Status (Item : in out Editor_Type; Message : String);

   -- Common UI workflow only. All entity operations are supplied by the page.
   procedure Execute
     (Item : in out Editor_Type; Action : Action_Kind;
      Id : Id_Type; Entity_Name : String;
      Reset_Form : not null access procedure;
      Save_Entity : not null access function return Boolean;
      Delete_Entity : not null access procedure;
      Refresh : not null access procedure);

private
   type Action_Button is new NAT.GUI.Buttons.Button_Type with record
      Action : Action_Kind := New_Item;
      Handler : Action_Handler := null;
   end record;
   overriding procedure On_Click (Item : in out Action_Button);
   type Action_Buttons is array (Action_Kind) of Action_Button;

   type Copy_Button_Type is new NAT.GUI.Buttons.Button_Type with record
      Handler : Copy_Handler := null;
   end record;
   overriding procedure On_Click (Item : in out Copy_Button_Type);

   type Editor_Type is tagged limited record
      Card, Top, Spacer, Fields, Actions : NAT.GUI.Panels.Panel_Type;
      Heading, Status : NAT.GUI.Labels.Label_Type;
      Buttons : Action_Buttons;
      Copy_Slot : NAT.GUI.Panels.Panel_Type;
      Copy_Button : Copy_Button_Type;
   end record;
end IMO.GUI.Components.Editor;
