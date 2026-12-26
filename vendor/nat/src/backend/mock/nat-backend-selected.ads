package NAT.Backend.Selected is
   type Fault_Type is (None, Create_Failure, Destroy_Failure, Reentrant_Create, Reentrant_Destroy);
   procedure Inject (Fault : Fault_Type);
   function Last_Handle return Handle_Type;
   function Last_Event return Event_Id;
   function Last_Activation return Event_Id;
   procedure Click (Event : Event_Id);
   procedure Queue_Click (Event : Event_Id);
   procedure Set_Dialog_Result (Result : Dialogs.Dialog_Result_Type);
   procedure Set_Dialog_Path (Path : String);
   procedure Queue_Modal_Click (Event : Event_Id);
   procedure Reuse_Next_Handle (Handle : Handle_Type);
   -- Internal test-only style inspection.
   type Style_Data is record
      Background, Foreground : Styles.Color_Type := (others => 0);
      Font_Size : Natural := 0;
      Font_Weight : Styles.Font_Weight_Type := Styles.Normal;
   end record;
   function Style_Of (Handle : Handle_Type) return Style_Data;
   function Style_Count return Natural;
   function Live_Count return Natural;
   function Driver return not null access Driver_Type'Class;
end NAT.Backend.Selected;
