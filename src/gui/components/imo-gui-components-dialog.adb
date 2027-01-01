with NAT.GUI;
with NAT.GUI.Dialogs;

package body IMO.GUI.Components.Dialog is
   Current_Parent : Window_Access := null;

   procedure Set_Parent (Parent : Window_Access) is
   begin
      Current_Parent := Parent;
   end Set_Parent;

   function Choose_File (Title : String) return String is
   begin
      if Current_Parent = null or else not Current_Parent.all.Is_Alive then
         raise NAT.GUI.GUI_Error with "Dialog owner is not alive";
      end if;
      return NAT.GUI.Dialogs.Open_File (Current_Parent.all, Title);
   end Choose_File;

   function Confirm_Delete (Message : String) return Boolean is
   begin
      if Current_Parent = null or else not Current_Parent.all.Is_Alive then
         raise NAT.GUI.GUI_Error with "Dialog owner is not alive";
      end if;
      return NAT.GUI.Dialogs.Confirm (Current_Parent.all, "Datensatz löschen", Message);
   end Confirm_Delete;
end IMO.GUI.Components.Dialog;
