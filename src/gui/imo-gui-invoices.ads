with NAT.GUI.Panels;
with NAT.GUI.Windows;
with IMO.Bank_Transactions;

package IMO.GUI.Invoices is
   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type);
   procedure Refresh;
   function Create_From_Bank_Transaction
     (Parent : in out NAT.GUI.Windows.Window_Type'Class;
      Transaction : IMO.Bank_Transactions.Bank_Transaction_Record_Type) return Boolean;
end IMO.GUI.Invoices;
