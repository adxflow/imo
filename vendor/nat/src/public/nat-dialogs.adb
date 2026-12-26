with NAT.Backend;
with NAT.Core.Lifetime;

package body NAT.Dialogs is
   procedure Message
     (Parent : in out Windows.Window_Type'Class; Title, Text : String;
      Kind : Message_Kind_Type := Information) is
      Result : constant Dialog_Result_Type :=
        Core.Lifetime.Message_Dialog (Parent'Address, Title, Text, Kind, False);
      pragma Unreferenced (Result);
   begin
      null;
   end Message;

   function Confirm
     (Parent : in out Windows.Window_Type'Class; Title, Text : String)
      return Boolean is
   begin
      return Core.Lifetime.Message_Dialog
        (Parent'Address, Title, Text, Information, True) = Accepted;
   end Confirm;

   function Open_File
     (Parent : in out Windows.Window_Type'Class; Title : String := "Open File")
      return String is
   begin
      return Core.Lifetime.File_Dialog (Parent'Address, Title, "", Backend.Open_File);
   end Open_File;

   function Save_File
     (Parent : in out Windows.Window_Type'Class; Title : String := "Save File";
      Default_Name : String := "") return String is
   begin
      return Core.Lifetime.File_Dialog (Parent'Address, Title, Default_Name, Backend.Save_File);
   end Save_File;

   function Select_Directory
     (Parent : in out Windows.Window_Type'Class; Title : String := "Select Directory")
      return String is
   begin
      return Core.Lifetime.File_Dialog (Parent'Address, Title, "", Backend.Select_Directory);
   end Select_Directory;

   procedure Create
     (Item : in out Dialog_Type; Parent : in out Windows.Window_Type'Class;
      Title : String; Width, Height : Positive) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Dialog, Title, Width, Height);
   end Create;

   procedure Add_Button
     (Item : in out Dialog_Type; Text : String; Result : Dialog_Result_Type) is
   begin
      Core.Lifetime.Dialog_Add_Button (Item'Address, Text, Result);
   end Add_Button;

   function Show_Modal (Item : in out Dialog_Type) return Dialog_Result_Type is
   begin
      return Core.Lifetime.Show_Modal (Item'Address);
   end Show_Modal;

   procedure End_Modal (Item : in out Dialog_Type; Result : Dialog_Result_Type) is
   begin
      Core.Lifetime.End_Modal (Item'Address, Result);
   end End_Modal;
end NAT.Dialogs;
