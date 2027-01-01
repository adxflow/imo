with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with NAT.GUI.Labels;
with NAT.GUI.Entries;
with NAT.GUI.Checkboxes;
with NAT.GUI.Selectors;
with NAT.GUI.Tabs;
with Ada.Text_IO;
procedure Test_Conformance is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Button : NAT.GUI.Buttons.Button_Type;
   Label : NAT.GUI.Labels.Label_Type;
   Entry_Field : NAT.GUI.Entries.Entry_Type;
   Checkbox : NAT.GUI.Checkboxes.Checkbox_Type;
   Selector : NAT.GUI.Selectors.Selector_Type;
   procedure Check (Condition : Boolean) is
   begin
      if not Condition then raise Program_Error with "Conformance failed"; end if;
   end Check;
begin
   -- All general-purpose containers, including windows, accept ordinary widgets.
   App.Create;
   Window.Create (App, "Direct children", 320, 200);
   Button.Create (Window, "Test");
   Label.Create (Window, "Label");
   Entry_Field.Create (Window, "Entry");
   Checkbox.Create (Window, "Check", True);
   Selector.Create (Window);
   Selector.Add_Item ("First");
   Selector.Set_Selected (1);
   Check (Button.Is_Alive and Label.Get_Text = "Label"
          and Entry_Field.Get_Text = "Entry" and Checkbox.Is_Checked
          and Selector.Get_Selected = 1);
   Window.Destroy;
   Check (not Button.Is_Alive and not Label.Is_Alive and not Entry_Field.Is_Alive
          and not Checkbox.Is_Alive and not Selector.Is_Alive);
   App.Destroy;

   -- Tabs share the same ownership and finalization rules as other containers.
   App.Create;
   Window.Create (App, "Tabs", 320, 200);
   declare
      Tab_Bar : NAT.GUI.Tabs.Tab_Bar_Type;
      Second : NAT.GUI.Tabs.Tab_Type;
   begin
      Tab_Bar.Create (Window);
      Check (Tab_Bar.Get_Selected = 0);
      declare
         First : NAT.GUI.Tabs.Tab_Type;
      begin
         First.Create (Tab_Bar, "First");
         Second.Create (Tab_Bar, "Second");
         Button.Create (First, "First button");
         Tab_Bar.Set_Selected (2);
         Check (Tab_Bar.Get_Selected = 2);
         begin
            Tab_Bar.Set_Selected (3);
            raise Program_Error with "Invalid tab index accepted";
         exception
            when NAT.GUI.GUI_Error => null;
         end;
         Check (Tab_Bar.Get_Selected = 2);
      end;
      Check (Second.Is_Alive and not Button.Is_Alive);
      Check (Tab_Bar.Get_Selected = 1);
      Button.Create (Second, "Second button");
      Tab_Bar.Destroy;
      Check (not Second.Is_Alive and not Button.Is_Alive);
   end;
   App.Destroy;
   Check (not Window.Is_Alive);
   Ada.Text_IO.Put_Line ("Tab lifetime tests passed");

   for Session in 1 .. 20 loop
      App.Create;
      for Cycle in 1 .. 50 loop
         Window.Create (App, "Conformance", 320, 200);
         Panel.Create (Window);
         Button.Create (Panel, "Test");
         Check (Button.Is_Alive);
         Window.Destroy;
         Check (not Window.Is_Alive and not Panel.Is_Alive and not Button.Is_Alive);
         Window.Destroy;
      end loop;
      App.Destroy;
      Check (not App.Is_Alive);
   end loop;
   Ada.Text_IO.Put_Line ("Backend conformance passed (1000 widget trees, 20 sessions)");
end Test_Conformance;
