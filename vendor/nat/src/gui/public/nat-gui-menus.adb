with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Menus is
   package Objects renames NAT.GUI.Core.Objects;

   type Menu_Access is access all Backend.Menu_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Menu_Access is
     (Menu_Access (Objects.Native (Item)));

   procedure Dispatch (Target : in out Objects.Public_Object) is
   begin
      Menu_Item_Type'Class (Target).On_Activate;
   end Dispatch;

   procedure On_Activate (Item : in out Menu_Item_Type) is
   begin
      null;
   end On_Activate;

   procedure Create (Item : in out Menu_Bar_Type;
                     Parent : in out Windows.Window_Type'Class) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Menu_Bar_Create (Backend.Window_Type'Class (Owner));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access);
   end Create;

   procedure Create (Item : in out Menu_Type;
                     Parent : in out Menu_Bar_Type'Class; Text : String) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Menu_Create (Backend.Menu_Bar_Type'Class (Owner), Text);
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access);
   end Create;

   procedure Create (Item : in out Menu_Item_Type;
                     Parent : in out Menu_Type'Class; Text : String) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Menu_Item_Create (Backend.Menu_Type'Class (Owner), Text, Ids (1));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch'Access));
   end Create;

   procedure Add_Separator (Item : in out Menu_Type) is
   begin
      Native (Item).Menu_Add_Separator;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Add_Separator;
end NAT.GUI.Menus;
