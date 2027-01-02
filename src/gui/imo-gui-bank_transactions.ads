with NAT.GUI.Panels;
with NAT.GUI.Buttons;
with IMO.Bank_Transactions;

package IMO.GUI.Bank_Transactions is
   procedure Build (Parent : in out NAT.GUI.Panels.Panel_Type;
                    New_Invoice_Button, New_Payment_Button : in out NAT.GUI.Buttons.Button_Type'Class);
   procedure Refresh;
   -- Update linked row colors after saving a new payment or invoice without rebuilding.
   procedure Assignment_Saved;
   function Selected_Invoice_Source return IMO.Bank_Transactions.Bank_Transaction_Record_Type;
   function Selected_Payment_Source return IMO.Bank_Transactions.Bank_Transaction_Record_Type;
   procedure Show_Assignment_Error (Message : String);
end IMO.GUI.Bank_Transactions;
