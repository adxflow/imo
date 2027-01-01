with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Checkboxes is
   package Objects renames NAT.GUI.Core.Objects;

   type Checkbox_Access is access all Backend.Checkbox_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Checkbox_Access is
     (Checkbox_Access (Objects.Native (Item)));

   procedure Dispatch (Target : in out Objects.Public_Object) is
   begin
      Checkbox_Type'Class (Target).On_Change;
   end Dispatch;

   procedure On_Change (Item : in out Checkbox_Type) is
   begin
      null;
   end On_Change;

   procedure Create (Item : in out Checkbox_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Text : String := ""; Checked : Boolean := False) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Checkbox_Create (Backend.Container_Type'Class (Owner), Text, Checked, Ids (1));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch'Access));
   end Create;

   procedure Set_Checked (Item : in out Checkbox_Type; Checked : Boolean) is
   begin
      Native (Item).Checkbox_Set_Checked (Checked);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Checked;

   function Is_Checked (Item : Checkbox_Type) return Boolean is
   begin
      return Native (Item).Checkbox_Is_Checked;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Is_Checked;
end NAT.GUI.Checkboxes;
