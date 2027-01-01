with NAT.GUI.Tables;

package IMO.GUI.Components.Table is
   type Selection_Handler is access procedure;
   type Table_Type is new NAT.GUI.Tables.Table_Type with private;

   overriding procedure On_Select (Item : in out Table_Type);
   overriding procedure On_Activate (Item : in out Table_Type);
   procedure Set_Handler (Item : in out Table_Type; Handler : Selection_Handler);

private
   type Table_Type is new NAT.GUI.Tables.Table_Type with record
      On_Row : Selection_Handler := null;
   end record;
end IMO.GUI.Components.Table;
