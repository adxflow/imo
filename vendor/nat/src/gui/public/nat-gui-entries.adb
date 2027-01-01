with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Entries is
   package Objects renames NAT.GUI.Core.Objects;

   type Entry_Access is access all Backend.Entry_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Entry_Access is
     (Entry_Access (Objects.Native (Item)));

   procedure Dispatch (Target : in out Objects.Public_Object) is
   begin
      Entry_Type'Class (Target).On_Change;
   end Dispatch;

   procedure On_Change (Item : in out Entry_Type) is
   begin
      null;
   end On_Change;

   procedure Create (Item : in out Entry_Type;
                     Parent : in out Containers.Container_Type'Class; Text : String := "") is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Entry_Create (Backend.Container_Type'Class (Owner), Text, Ids (1));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch'Access));
   end Create;

   procedure Set_Text (Item : in out Entry_Type; Text : String) is
   begin
      Native (Item).Entry_Set_Text (Text);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Text;

   function Get_Text (Item : Entry_Type) return String is
   begin
      return Native (Item).Entry_Get_Text;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Get_Text;
end NAT.GUI.Entries;
