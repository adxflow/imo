with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Labels is
   package Objects renames NAT.GUI.Core.Objects;

   type Label_Access is access all Backend.Label_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Label_Access is
     (Label_Access (Objects.Native (Item)));

   procedure Create (Item : in out Label_Type;
                     Parent : in out Containers.Container_Type'Class; Text : String := "") is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Label_Create (Backend.Container_Type'Class (Owner), Text);
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access);
   end Create;

   procedure Set_Text (Item : in out Label_Type; Text : String) is
   begin
      Native (Item).Label_Set_Text (Text);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Text;

   function Get_Text (Item : Label_Type) return String is
   begin
      return Native (Item).Label_Get_Text;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Get_Text;

   procedure Set_Text_Alignment (Item : in out Label_Type; Alignment : Styles.Text_Alignment_Type) is
   begin
      Native (Item).Label_Set_Text_Alignment
        ((case Alignment is
           when Styles.Left => Backend.Left,
           when Styles.Center => Backend.Center,
           when Styles.Right => Backend.Right));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Text_Alignment;
end NAT.GUI.Labels;
