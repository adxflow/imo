with NAT.GUI.Panels;
with IMO.Bank_Transactions;

package IMO.GUI.Invoices is
   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type);
   procedure Refresh;
   procedure Prepare_From_Bank_Transaction (Transaction : IMO.Bank_Transactions.Bank_Transaction_Record_Type);
end IMO.GUI.Invoices;
