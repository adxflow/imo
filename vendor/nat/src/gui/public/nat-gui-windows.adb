with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
package body NAT.GUI.Windows is
   package Objects renames NAT.GUI.Core.Objects;

   type Window_Access is access all Backend.Window_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Window_Access is
     (Window_Access (Objects.Native (Item)));

   procedure Create (Item : in out Window_Type;
                     Parent : in out Application.Application_Type'Class; Text : String; Width, Height : Positive) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
         pragma Unreferenced (Ids);
      begin
         return Driver.Window_Create (Backend.Application_Type'Class (Owner), Text, Width, Height);
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access);
   end Create;

   procedure Begin_Update (Item : in out Window_Type) is
   begin
      Native (Item).Window_Begin_Update;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Begin_Update;

   procedure End_Update (Item : in out Window_Type) is
   begin
      Native (Item).Window_End_Update;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end End_Update;
end NAT.GUI.Windows;
