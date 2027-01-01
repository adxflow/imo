with Ada.Text_IO;
with Interfaces.C;
with System;
with System.Storage_Elements;
with NAT.GUI.Application;
with NAT.GUI.Windows;
with NAT.GUI.Panels;
with NAT.GUI.Selectors;

procedure Test_Win32_Selectors is
   package C renames Interfaces.C;
   package SSE renames System.Storage_Elements;
   subtype Word is SSE.Integer_Address;
   use type C.int;
   use type C.long;
   use type System.Address;
   use type SSE.Integer_Address;

   function Find_Window (Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowW";
   function Find_Child (Parent, After, Class_Name, Caption : System.Address) return System.Address
     with Import, Convention => C, External_Name => "FindWindowExW";
   function Is_Enabled (Target : System.Address) return C.int
     with Import, Convention => C, External_Name => "IsWindowEnabled";
   function Send_Message (Target : System.Address; Message : C.unsigned;
                          W_Param, L_Param : Word) return Word
     with Import, Convention => C, External_Name => "SendMessageW";
   type Rect is record
      Left, Top, Right, Bottom : C.long;
   end record with Convention => C;
   function Window_Rect (Target : System.Address; Area : access Rect) return C.int
     with Import, Convention => C, External_Name => "GetWindowRect";
   function System_Metric (Index : C.int) return C.int
     with Import, Convention => C, External_Name => "GetSystemMetrics";

   Class_Name : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT.Win32"));
   Caption : aliased constant C.wchar_array := C.To_C (Wide_String'("NAT Win32 selector regression"));
   Combo_Class : aliased constant C.wchar_array := C.To_C (Wide_String'("COMBOBOX"));
   CB_Getdroppedcontrolrect : constant C.unsigned := 16#0152#;
   CB_Getitemheight : constant C.unsigned := 16#0154#;
   App : NAT.GUI.Application.Application_Type;
   Window : NAT.GUI.Windows.Window_Type;
   Panel : NAT.GUI.Panels.Panel_Type;
   Selector : NAT.GUI.Selectors.Selector_Type;
   Frame, Panel_Handle, Combo : System.Address;
   One, Five, Ten, Twenty : Integer;

   procedure Check (Condition : Boolean; Context : String) is
   begin
      if not Condition then raise Program_Error with Context; end if;
   end Check;

   function Popup_Height return Integer is
      Closed, Dropped : aliased Rect;
   begin
      Check (Window_Rect (Combo, Closed'Access) /= 0, "Closed selector geometry unavailable");
      Check (Send_Message (Combo, CB_Getdroppedcontrolrect, 0,
                           SSE.To_Integer (Dropped'Address)) /= 0,
             "Dropped selector geometry unavailable");
      return Integer (Dropped.Bottom - Dropped.Top - (Closed.Bottom - Closed.Top));
   end Popup_Height;

   procedure Check_Rows (Height : Integer; Rows : Positive) is
      Row_Height : constant Word := Send_Message (Combo, CB_Getitemheight, 0, 0);
      Border : constant Integer := Integer (System_Metric (6)); -- SM_CYBORDER
   begin
      Check (Row_Height > 0 and Row_Height < Word (Integer'Last / 10),
             "Native selector row height unavailable");
      Check (Height >= Rows * Integer (Row_Height) - 2 * Border
             and Height <= Rows * Integer (Row_Height) + 4 * Border,
             "Unexpected dropdown height:" & Integer'Image (Height)
             & " for" & Positive'Image (Rows) & " rows");
   end Check_Rows;
begin
   App.Create;
   Window.Create (App, "NAT Win32 selector regression", 500, 300);
   Panel.Create (Window);
   Selector.Create (Panel);
   Window.Show;
   Frame := Find_Window (Class_Name'Address, Caption'Address);
   Check (Frame /= System.Null_Address, "Native test frame missing");
   Panel_Handle := Find_Child (Frame, System.Null_Address, Class_Name'Address, System.Null_Address);
   Check (Panel_Handle /= System.Null_Address, "Native test panel missing");
   Combo := Find_Child (Panel_Handle, System.Null_Address, Combo_Class'Address, System.Null_Address);
   Check (Combo /= System.Null_Address, "Native selector missing");

   Check (Is_Enabled (Combo) = 0, "Empty selector enabled");
   Selector.Add_Item ("First");
   Check (Is_Enabled (Combo) /= 0 and Selector.Get_Selected = 0,
          "First item must enable without selecting");
   One := Popup_Height;
   Check_Rows (One, 1);
   for I in 2 .. 5 loop
      Selector.Add_Item (Integer'Image (I));
   end loop;
   Selector.Set_Selected (3);
   Five := Popup_Height;
   Check_Rows (Five, 5);
   Check (Five > One, "Dropdown did not grow");
   for I in 6 .. 10 loop
      Selector.Add_Item (Integer'Image (I));
   end loop;
   Ten := Popup_Height;
   Check_Rows (Ten, 10);
   for I in 11 .. 20 loop
      Selector.Add_Item (Integer'Image (I));
   end loop;
   Twenty := Popup_Height;
   Check (Twenty = Ten and Ten > Five, "Dropdown did not cap at ten rows");
   Check (Selector.Get_Selected = 3, "Growing dropdown changed selection");
   Window.Show;
   Check_Rows (Popup_Height, 10);
   Selector.Set_Font_Size (14);
   Check_Rows (Popup_Height, 10);

   Selector.Clear;
   Check (Is_Enabled (Combo) = 0 and Selector.Get_Selected = 0,
          "Clear must disable and deselect");
   Selector.Clear;
   Selector.Add_Item ("");
   Check (Is_Enabled (Combo) /= 0, "Empty text is still a valid item");
   Check_Rows (Popup_Height, 1);
   Selector.Set_Selected (1);
   Check (Selector.Get_Selected = 1, "Repopulated selector is not selectable");
   App.Destroy;
   Ada.Text_IO.Put_Line ("Win32 selector sizing tests passed");
end Test_Win32_Selectors;
