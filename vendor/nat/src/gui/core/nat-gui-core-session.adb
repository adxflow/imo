with Ada.Task_Identification;
package body NAT.GUI.Core.Session is
   use Ada.Task_Identification;
   protected Owner is
      function Accessible return Boolean;
      procedure Claim;
      procedure Check;
      procedure Release;
   private
      Task_Id_Value : Task_Id := Null_Task_Id;
   end Owner;
   protected body Owner is
      function Accessible return Boolean is
      begin
         if Task_Id_Value = Null_Task_Id then return False; end if;
         if Task_Id_Value /= Current_Task then raise GUI_Error with "Wrong GUI task"; end if;
         return True;
      end Accessible;
      procedure Claim is
      begin
         if Task_Id_Value /= Null_Task_Id then raise GUI_Error with "Session already active"; end if;
         Task_Id_Value := Current_Task;
      end Claim;
      procedure Check is
      begin
         if Task_Id_Value /= Current_Task then raise GUI_Error with "Wrong GUI task or no session"; end if;
      end Check;
      procedure Release is
      begin
         if Task_Id_Value /= Current_Task then
            raise GUI_Error with "Wrong GUI task or no session";
         end if;
         Task_Id_Value := Null_Task_Id;
      end Release;
   end Owner;
   function Accessible return Boolean is (Owner.Accessible);
   procedure Claim is begin Owner.Claim; end Claim;
   procedure Check is begin Owner.Check; end Check;
   procedure Release is begin Owner.Release; end Release;
end NAT.GUI.Core.Session;
