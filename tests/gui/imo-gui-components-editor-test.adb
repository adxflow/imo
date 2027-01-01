with IMO.GUI.Components.Utils;

package body IMO.GUI.Components.Editor.Test is
   Copy_Count : Natural := 0;

   procedure Perform (Action : IMO.GUI.Components.Utils.Action_Kind) is
      pragma Unreferenced (Action);
   begin
      raise Program_Error with "Unexpected editor action";
   end Perform;

   procedure Copy is
   begin
      Copy_Count := Copy_Count + 1;
   end Copy;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Exercise (Parent : in out NAT.GUI.Panels.Panel_Type) is
      Item : Editor_Type;
   begin
      Copy_Count := 0;
      Item.Create (Parent, "Copy test", Perform'Access, On_Copy => Copy'Access);
      Check (not Item.Copy_Button.Is_Alive, "Copy button without selection");
      Item.Set_Selected (True);
      Check (Item.Copy_Button.Is_Alive, "Copy button not created for selection");
      Item.Set_Selected (True);
      Check (Item.Copy_Button.Is_Alive, "Copy button lost on repeated selection");
      Item.Copy_Button.On_Click;
      Check (Copy_Count = 1, "Copy callback not dispatched");
      Item.Set_Selected (False);
      Check (not Item.Copy_Button.Is_Alive, "Copy button not removed");
      Item.Set_Selected (True);
      Check (Item.Copy_Button.Is_Alive, "Copy button not recreated");
      Item.Copy_Button.On_Click;
      Check (Copy_Count = 2, "Recreated copy button lost callback");
      Item.Set_Selected (False);

      -- Editors without copy support must not create a copy button.
      declare
         Plain : Editor_Type;
      begin
         Plain.Create (Parent, "Plain editor", Perform'Access);
         Plain.Set_Selected (True);
         Check (not Plain.Copy_Button.Is_Alive, "Unexpected copy button");
      end;
   end Exercise;
end IMO.GUI.Components.Editor.Test;
