with NAT.Windows;

package IMO.GUI.Components.Dialog is
   -- The shell owns the window. A null reference clears the dialog owner.
   type Window_Access is access all NAT.Windows.Window_Type;

   procedure Set_Parent (Parent : Window_Access);
   function Confirm_Delete (Message : String) return Boolean;
end IMO.GUI.Components.Dialog;
