with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Tabs is
   package Objects renames NAT.GUI.Core.Objects;

   type Tab_Bar_Access is access all Backend.Tab_Bar_Type'Class;
   function Native_Bar (Item : Objects.Public_Object) return not null Tab_Bar_Access is
     (Tab_Bar_Access (Objects.Native (Item)));

   type Tab_Access is access all Backend.Tab_Type'Class;
   function Native_Tab (Item : Objects.Public_Object) return not null Tab_Access is
     (Tab_Access (Objects.Native (Item)));

   procedure Dispatch (Target : in out Objects.Public_Object) is
   begin
      Tab_Bar_Type'Class (Target).On_Change;
   end Dispatch;

   procedure Create (Item : in out Tab_Bar_Type;
                     Parent : in out Containers.Container_Type'Class) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Tab_Bar_Create (Backend.Container_Type'Class (Owner), Ids (1));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch'Access));
   end Create;

   procedure Set_Selected (Item : in out Tab_Bar_Type; Index : Positive) is
   begin
      Native_Bar (Item).Tab_Bar_Set_Selected (Index);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Selected;

   function Get_Selected (Item : Tab_Bar_Type) return Natural is
   begin
      return Native_Bar (Item).Tab_Bar_Get_Selected;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Get_Selected;

   procedure Create (Item : in out Tab_Type;
                     Parent : in out Tab_Bar_Type'Class; Text : String) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Tab_Create (Backend.Tab_Bar_Type'Class (Owner), Text);
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access);
   end Create;

   procedure Set_Layout (Item : in out Tab_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2) is
   begin
      Objects.Require_Empty (Item);
      Native_Tab (Item).Container_Set_Layout
        ((case Mode is
           when Layout.Vertical => Backend.Vertical,
           when Layout.Horizontal => Backend.Horizontal,
           when Layout.Grid => Backend.Grid),
         Padding, Spacing, Columns);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Layout;
end NAT.GUI.Tabs;
