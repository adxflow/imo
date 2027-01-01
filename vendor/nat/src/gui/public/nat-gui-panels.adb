with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Panels is
   package Objects renames NAT.GUI.Core.Objects;

   type Panel_Access is access all Backend.Panel_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Panel_Access is
     (Panel_Access (Objects.Native (Item)));

   procedure Create (Item : in out Panel_Type;
                     Parent : in out Containers.Container_Type'Class;
                     Expand : Boolean := True) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Panel_Create (Backend.Container_Type'Class (Owner), Expand);
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access);
   end Create;

   procedure Set_Layout (Item : in out Panel_Type; Mode : Layout.Layout_Type;
                         Padding : Natural := 4; Spacing : Natural := 4;
                         Columns : Positive := 2) is
   begin
      Objects.Require_Empty (Item);
      Native (Item).Container_Set_Layout
        ((case Mode is
           when Layout.Vertical => Backend.Vertical,
           when Layout.Horizontal => Backend.Horizontal,
           when Layout.Grid => Backend.Grid),
         Padding, Spacing, Columns);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Layout;
end NAT.GUI.Panels;
