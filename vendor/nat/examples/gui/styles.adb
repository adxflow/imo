with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Labels;
with NAT.GUI.Entries;
with NAT.GUI.Buttons;
with NAT.GUI.Layout;
with NAT.GUI.Styles;

procedure Styles is
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel, Actions : NAT.GUI.Panels.Panel_Type;
   Heading, Subtitle, Warning : NAT.GUI.Labels.Label_Type;
   Entry_Field : NAT.GUI.Entries.Entry_Type;
   Primary, Success : NAT.GUI.Buttons.Button_Type;
begin
   App.Create;
   Window.Create (App, "NAT - Styles", 560, 320);
   Panel.Create (Window);
   Panel.Set_Layout (NAT.GUI.Layout.Vertical, Padding => 16, Spacing => 12);
   Panel.Set_Background ((240, 242, 245));

   Heading.Create (Panel, "Native Ada Application Toolkit");
   Heading.Set_Font_Size (20);
   Heading.Set_Text_Alignment (NAT.GUI.Styles.Center);
   Heading.Set_Font_Weight (NAT.GUI.Styles.Bold);
   Heading.Set_Foreground ((36, 54, 75));

   Subtitle.Create (Panel, "Native widget styling");
   Subtitle.Set_Foreground ((70, 80, 95));
   Entry_Field.Create (Panel, "Hello NAT!");
   Entry_Field.Set_Background ((255, 255, 255));
   Entry_Field.Set_Foreground ((34, 34, 34));
   Entry_Field.Set_Font_Size (12);

   Actions.Create (Panel, Expand => False);
   Actions.Set_Layout (NAT.GUI.Layout.Horizontal, Padding => 0, Spacing => 8);
   Primary.Create (Actions, "Primary Button");
   Primary.Set_Minimum_Size (160, 36);
   Primary.Set_Text_Alignment (NAT.GUI.Styles.Left);
   Primary.Set_Background ((37, 99, 235));
   Primary.Set_Foreground ((255, 255, 255));
   Primary.Set_Font_Weight (NAT.GUI.Styles.Bold);

   Success.Create (Actions, "Success Button");
   Success.Set_Background ((21, 128, 61));
   Success.Set_Foreground ((255, 255, 255));

   Warning.Create (Panel, "Warning Label");
   Warning.Set_Text_Alignment (NAT.GUI.Styles.Right);
   Warning.Set_Background ((254, 242, 242));
   Warning.Set_Foreground ((185, 28, 28));
   Warning.Set_Font_Weight (NAT.GUI.Styles.Bold);

   Window.Show;
   App.Run;
end Styles;
