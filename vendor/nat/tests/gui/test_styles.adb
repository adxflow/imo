with Ada.Text_IO;
with NAT.GUI;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Entries;
with NAT.GUI.Buttons;
with NAT.GUI.Menus;
with NAT.GUI.Styles;
with Test_PNG_Data;

procedure Test_Styles is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Label : NAT.GUI.Labels.Label_Type;
   Entry_Field : NAT.GUI.Entries.Entry_Type;
   Button : NAT.GUI.Buttons.Button_Type;
   Menu_Bar : NAT.GUI.Menus.Menu_Bar_Type;
   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with "Style test failed: " & Context; end if;
   end Check;
begin
   begin
      Label.Set_Font_Size (18);
      raise Program_Error with "Unbound style target accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;

   begin
      Label.Set_Minimum_Size (80, 20);
      raise Program_Error with "Unbound minimum size accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;
   begin
      Button.Set_Text_Alignment (NAT.GUI.Styles.Left);
      raise Program_Error with "Unbound alignment accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;

   begin
      Button.Set_Icon (Test_PNG_Data.Empty);
      raise Program_Error with "Unbound icon accepted";
   exception
      when NAT.GUI.GUI_Error => null;
   end;

   for Cycle in 1 .. 4 loop
      App.Create;
      Window.Create (App, "Style test", 480, 320);
      Panel.Create (Window);
      Label.Create (Panel, "Label");
      Entry_Field.Create (Panel, "Entry");
      Button.Create (Panel, "Button");
      Menu_Bar.Create (Window);

      Panel.Set_Background ((245, 245, 245));
      Panel.Set_Minimum_Size (180);
      Window.Set_Minimum_Size (320, 200);
      Label.Set_Minimum_Size (100, 24);
      Button.Set_Minimum_Size (0, 32);
      for Alignment in NAT.GUI.Styles.Text_Alignment_Type loop
         Label.Set_Text_Alignment (Alignment);
         Button.Set_Text_Alignment (Alignment);
      end loop;
      Label.Set_Minimum_Size (0);
      Button.Set_Minimum_Size (0, 0);
      for I in 1 .. 20 loop
         Label.Set_Font_Size (10 + I);
         Label.Set_Font_Weight (NAT.GUI.Styles.Bold);
         Label.Set_Foreground ((0, 0, 0));
         Label.Set_Background ((255, 255, 255));
         Label.Set_Font_Weight (NAT.GUI.Styles.Normal);
         Label.Set_Font_Size (12);
      end loop;
      Entry_Field.Set_Background ((255, 255, 255));
      Entry_Field.Set_Foreground ((0, 0, 0));
      Entry_Field.Set_Font_Size (12);
      Entry_Field.Set_Font_Weight (NAT.GUI.Styles.Bold);
      Button.Set_Background ((37, 99, 235));
      Button.Set_Foreground ((255, 255, 255));
      Button.Set_Icon (Test_PNG_Data.PNG);
      begin
         Button.Set_Icon ((1, 2, 3));
         raise Program_Error with "Malformed PNG accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      Button.Set_Icon (Test_PNG_Data.Empty);
      Button.Set_Icon (Test_PNG_Data.PNG);
      Check (Label.Get_Text = "Label" and Entry_Field.Get_Text = "Entry", "styles changed text");
      begin
         Menu_Bar.Set_Font_Size (12);
         raise Program_Error with "Unsupported menu style accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      begin
         Menu_Bar.Set_Minimum_Size (120);
         raise Program_Error with "Unsupported menu minimum size accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      -- Repeated updates and scoped finalization release native style resources.
      declare
         Local : NAT.GUI.Labels.Label_Type;
      begin
         Local.Create (Panel, "Local");
         Local.Set_Font_Size (18);
         Local.Set_Background ((255, 0, 0));
      end;
      Check (Panel.Is_Alive, "child finalization");
      Window.Destroy;
      Check (not Label.Is_Alive and not Entry_Field.Is_Alive, "parent destruction");
      begin
         Entry_Field.Set_Background ((0, 0, 0));
         raise Program_Error with "Destroyed style target accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      begin
         Label.Set_Text_Alignment (NAT.GUI.Styles.Right);
         raise Program_Error with "Destroyed alignment target accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      begin
         Button.Set_Minimum_Size (100);
         raise Program_Error with "Destroyed minimum size target accepted";
      exception
         when NAT.GUI.GUI_Error => null;
      end;
      App.Destroy;
   end loop;
   Ada.Text_IO.Put_Line ("Style tests passed");
end Test_Styles;
