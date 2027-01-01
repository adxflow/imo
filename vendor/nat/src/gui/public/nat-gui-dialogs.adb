with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
with NAT.GUI.Core.Events;

package body NAT.GUI.Dialogs is
   package Objects renames NAT.GUI.Core.Objects;
   package Events renames NAT.GUI.Core.Events;
   type Window_Access is access all Backend.Window_Type'Class;
   type Dialog_Access is access all Backend.Dialog_Type'Class;

   function Native_Window (Item : Windows.Window_Type'Class) return not null Window_Access is
     (Window_Access (Objects.Native (Item)));
   function Native (Item : Dialog_Type) return not null Dialog_Access is
     (Dialog_Access (Objects.Native (Item)));

   function To_Backend (Kind : Message_Kind_Type) return Backend.Message_Kind_Type is
     (case Kind is
        when Information => Backend.Information,
        when Warning => Backend.Warning,
        when Error => Backend.Error);
   function To_Backend (Result : Dialog_Result_Type) return Backend.Dialog_Result_Type is
     (case Result is when Accepted => Backend.Accepted, when Cancelled => Backend.Cancelled);
   function To_Public (Result : Backend.Dialog_Result_Type) return Dialog_Result_Type is
     (case Result is when Backend.Accepted => Accepted, when Backend.Cancelled => Cancelled);

   procedure Message
     (Parent : in out Windows.Window_Type'Class; Title, Text : String;
      Kind : Message_Kind_Type := Information) is
      Owner : constant Window_Access := Native_Window (Parent);
      Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Events.Begin_Modal (Objects.Reference (Parent), Events.Standard);
      begin
         Driver.Dialog_Show_Message (Owner.all, Title, Text, To_Backend (Kind));
      exception
         when others => Events.Finish_Modal; raise;
      end;
      Events.Finish_Modal;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Message;

   function Confirm
     (Parent : in out Windows.Window_Type'Class; Title, Text : String) return Boolean is
      Owner : constant Window_Access := Native_Window (Parent);
      Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Events.Begin_Modal (Objects.Reference (Parent), Events.Standard);
      begin
         declare
            R : constant Boolean := Driver.Dialog_Confirm (Owner.all, Title, Text);
         begin
            Events.Finish_Modal;
            return R;
         end;
      exception
         when others => Events.Finish_Modal; raise;
      end;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Confirm;

   type File_Choice is (Open_Mode, Save_Mode, Directory_Mode);
   function Choose_File (Parent : in out Windows.Window_Type'Class; Title, Default_Name : String;
                         Mode : File_Choice) return String is
      Owner : constant Window_Access := Native_Window (Parent);
      Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
   begin
      Events.Begin_Modal (Objects.Reference (Parent), Events.Standard);
      begin
         declare
            R : constant String :=
              (case Mode is
                 when Open_Mode => Driver.Dialog_Select_File (Owner.all, Title),
                 when Save_Mode => Driver.Dialog_Select_Save_Path (Owner.all, Title, Default_Name),
                 when Directory_Mode => Driver.Dialog_Select_Directory (Owner.all, Title));
         begin
            Events.Finish_Modal;
            return R;
         end;
      exception
         when others => Events.Finish_Modal; raise;
      end;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Choose_File;

   function Open_File
     (Parent : in out Windows.Window_Type'Class; Title : String := "Open File") return String is
     (Choose_File (Parent, Title, "", Open_Mode));

   function Save_File
     (Parent : in out Windows.Window_Type'Class; Title : String := "Save File";
      Default_Name : String := "") return String is
     (Choose_File (Parent, Title, Default_Name, Save_Mode));

   function Select_Directory
     (Parent : in out Windows.Window_Type'Class; Title : String := "Select Directory") return String is
     (Choose_File (Parent, Title, "", Directory_Mode));

   procedure Create
     (Item : in out Dialog_Type; Parent : in out Windows.Window_Type'Class;
      Title : String; Width, Height : Positive) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Dialog_Create (Backend.Window_Type'Class (Owner), Title, Width, Height);
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Modal_Root => True);
   end Create;

   procedure Add_Button (Item : in out Dialog_Type; Text : String; Result : Dialog_Result_Type) is
      Object : constant Dialog_Access := Native (Item);
   begin
      if Events.Active_Root = Objects.Reference (Item) then
         raise GUI_Error with "Cannot add active dialog response button";
      end if;
      Object.Dialog_Add_Response_Button (Text, To_Backend (Result));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Add_Button;

   function Show_Modal (Item : in out Dialog_Type) return Dialog_Result_Type is
      Object : constant Dialog_Access := Native (Item);
   begin
      Events.Begin_Modal (Objects.Reference (Item), Events.Custom);
      begin
         declare
            R : constant Dialog_Result_Type := To_Public (Object.Dialog_Run_Modal);
         begin
            Events.Finish_Modal;
            return R;
         end;
      exception
         when others => Events.Finish_Modal; raise;
      end;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Show_Modal;

   procedure End_Modal (Item : in out Dialog_Type; Result : Dialog_Result_Type) is
      Object : constant Dialog_Access := Native (Item);
      Root : constant Binding_Access := Objects.Reference (Item);
   begin
      if Events.Active_Custom /= Root then raise GUI_Error with "Dialog is not modal"; end if;
      Object.Dialog_End_Modal (To_Backend (Result));
      Events.Mark_Closing (Root);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end End_Modal;
end NAT.GUI.Dialogs;
