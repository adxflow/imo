with NAT.GUI.Windows;

package IMO.GUI.Components.Dialog is
   -- The shell owns the window. A null reference clears the dialog owner.
   type Window_Access is access all NAT.GUI.Windows.Window_Type;

   procedure Set_Parent (Parent : Window_Access);
   function Choose_File (Title : String) return String;
   function Confirm_Delete (Message : String) return Boolean;
end IMO.GUI.Components.Dialog;
