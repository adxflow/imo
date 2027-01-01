with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Selectors is
   package Objects renames NAT.GUI.Core.Objects;

   type Selector_Access is access all Backend.Selector_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Selector_Access is
     (Selector_Access (Objects.Native (Item)));

   procedure Dispatch (Target : in out Objects.Public_Object) is
   begin
      Selector_Type'Class (Target).On_Change;
   end Dispatch;

   procedure On_Change (Item : in out Selector_Type) is
   begin
      null;
   end On_Change;

   procedure Create (Item : in out Selector_Type;
                     Parent : in out Containers.Container_Type'Class) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Selector_Create (Backend.Container_Type'Class (Owner), Ids (1));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch'Access));
   end Create;

   procedure Add_Item (Item : in out Selector_Type; Text : String) is
   begin
      Native (Item).Selector_Add_Item (Text);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Add_Item;

   procedure Clear (Item : in out Selector_Type) is
   begin
      Native (Item).Selector_Clear;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Clear;

   procedure Set_Selected (Item : in out Selector_Type; Index : Natural) is
   begin
      Native (Item).Selector_Set_Selected (Index);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Selected;

   function Get_Selected (Item : Selector_Type) return Natural is
   begin
      return Native (Item).Selector_Get_Selected;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Get_Selected;
end NAT.GUI.Selectors;
