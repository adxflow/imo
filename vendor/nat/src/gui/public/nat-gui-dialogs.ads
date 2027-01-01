with NAT.GUI.Containers;
with NAT.GUI.Windows;

package NAT.GUI.Dialogs is

   type Message_Kind_Type is (Information, Warning, Error);
   type Dialog_Result_Type is (Accepted, Cancelled);

   -- Standard dialogs

   procedure Message
     (Parent : in out Windows.Window_Type'Class;
      Title  : String;
      Text   : String;
      Kind   : Message_Kind_Type := Information);

   function Confirm
     (Parent : in out Windows.Window_Type'Class;
      Title  : String;
      Text   : String) return Boolean;

   function Open_File
     (Parent : in out Windows.Window_Type'Class;
      Title  : String := "Open File") return String;

   function Save_File
     (Parent       : in out Windows.Window_Type'Class;
      Title        : String := "Save File";
      Default_Name : String := "") return String;

   function Select_Directory
     (Parent : in out Windows.Window_Type'Class;
      Title  : String := "Select Directory") return String;

   -- Custom dialogs

   type Dialog_Type is new Containers.Container_Type with private;

   procedure Create
     (Item   : in out Dialog_Type;
      Parent : in out Windows.Window_Type'Class;
      Title  : String;
      Width  : Positive;
      Height : Positive)
     with Post => Item.Is_Alive;

   procedure Add_Button
     (Item   : in out Dialog_Type;
      Text   : String;
      Result : Dialog_Result_Type);

   function Show_Modal
     (Item : in out Dialog_Type) return Dialog_Result_Type;

   procedure End_Modal
     (Item   : in out Dialog_Type;
      Result : Dialog_Result_Type);

private

   type Dialog_Type is new Containers.Container_Type with null record;

end NAT.GUI.Dialogs;
