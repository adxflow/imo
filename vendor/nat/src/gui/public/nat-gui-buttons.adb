with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Buttons is
   package Objects renames NAT.GUI.Core.Objects;

   type Button_Access is access all Backend.Button_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Button_Access is
     (Button_Access (Objects.Native (Item)));

   procedure Dispatch (Target : in out Objects.Public_Object) is
   begin
      Button_Type'Class (Target).On_Click;
   end Dispatch;

   procedure On_Click (Item : in out Button_Type) is
   begin
      null;
   end On_Click;

   procedure Create (Item : in out Button_Type;
                     Parent : in out Containers.Container_Type'Class; Text : String) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Button_Create (Backend.Container_Type'Class (Owner), Text, Ids (1));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch'Access));
   end Create;

   procedure Set_Text_Alignment (Item : in out Button_Type; Alignment : Styles.Text_Alignment_Type) is
   begin
      Native (Item).Button_Set_Text_Alignment
        ((case Alignment is
           when Styles.Left => Backend.Left,
           when Styles.Center => Backend.Center,
           when Styles.Right => Backend.Right));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Text_Alignment;

   procedure Set_Icon (Item : in out Button_Type; Data : Ada.Streams.Stream_Element_Array) is
   begin
      Native (Item).Button_Set_Icon (Data);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Icon;
end NAT.GUI.Buttons;
