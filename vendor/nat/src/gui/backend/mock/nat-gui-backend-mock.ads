with System;

package NAT.GUI.Backend.Mock is
   -- Native identities are private to this adapter.
   type Handle_Type is new Natural;
   No_Handle : constant Handle_Type := 0;
   subtype Object_Handle is Handle_Type range 1 .. Handle_Type'Last;

   type Fault_Type is (None, Create_Failure, Destroy_Failure, Reentrant_Create, Reentrant_Destroy);
   -- The test supplies the reentrant operation; Mock has no Core dependency.
   type Reentry_Handler is access procedure (Item : System.Address);
   procedure Inject (Fault : Fault_Type; Action : Reentry_Handler := null);
   function Last_Handle return Handle_Type;
   function Last_Event return Event_Id;
   function Last_Activation return Event_Id;
   function Column_Event (Handle : Handle_Type; Column : Positive) return Event_Id;
   function Column_Title (Handle : Handle_Type; Column : Positive) return String;
   procedure Click (Event : Event_Id);
   procedure Queue_Click (Event : Event_Id);
   procedure Set_Dialog_Result (Result : Dialog_Result_Type);
   procedure Set_Dialog_Path (Path : String);
   procedure Queue_Modal_Click (Event : Event_Id);
   procedure Reuse_Next_Handle (Handle : Handle_Type);
   -- Internal test-only style inspection.
   type Style_Data is record
      Background, Foreground : Color_Type := (others => 0);
      Font_Size : Natural := 0;
      Font_Weight : Font_Weight_Type := Normal;
   end record;
   function Style_Of (Handle : Handle_Type) return Style_Data;
   function Style_Count return Natural;
   function Live_Count return Natural;
   function Driver return not null access Driver_Type'Class;
end NAT.GUI.Backend.Mock;
