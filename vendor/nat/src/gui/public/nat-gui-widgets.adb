with NAT.GUI.Backend;
with NAT.GUI.Core.Objects;

package body NAT.GUI.Widgets is
   package Objects renames NAT.GUI.Core.Objects;
   type Widget_Access is access all Backend.Widget_Type'Class;

   function Native (Item : Widget_Type) return not null Widget_Access is
      Object : constant Objects.Object_Access := Objects.Native (Item);
   begin
      if Object.all not in Backend.Widget_Type'Class then
         raise GUI_Error with "Styles are not supported for this widget";
      end if;
      return Widget_Access (Object);
   end Native;

   function Is_Alive (Item : Widget_Type) return Boolean is (Objects.Is_Alive (Item));

   procedure Destroy (Item : in out Widget_Type) is
   begin
      Objects.Destroy (Item);
   end Destroy;

   overriding procedure Finalize (Item : in out Widget_Type) is
   begin
      Objects.Finalize (Item);
   end Finalize;

   procedure Show (Item : in out Widget_Type) is
      Object : constant Objects.Object_Access := Objects.Native (Item);
   begin
      if Object.all in Backend.Dialog_Type'Class then
         raise GUI_Error with "Use Show_Modal for dialogs";
      elsif Object.all in Backend.Widget_Type'Class then
         Backend.Widget_Type'Class (Object.all).Widget_Show;
      end if;
      -- Native menus and their items are shown with their owning frame.
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Show;

   procedure Set_Background (Item : in out Widget_Type; Color : Styles.Color_Type) is
   begin
      Native (Item).Widget_Set_Background
        ((Backend.Color_Component (Color.Red),
          Backend.Color_Component (Color.Green),
          Backend.Color_Component (Color.Blue)));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Background;

   procedure Set_Foreground (Item : in out Widget_Type; Color : Styles.Color_Type) is
   begin
      Native (Item).Widget_Set_Foreground
        ((Backend.Color_Component (Color.Red),
          Backend.Color_Component (Color.Green),
          Backend.Color_Component (Color.Blue)));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Foreground;

   procedure Set_Font_Size (Item : in out Widget_Type; Size : Positive) is
   begin
      Native (Item).Widget_Set_Font_Size (Size);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Font_Size;

   procedure Set_Font_Weight (Item : in out Widget_Type; Weight : Styles.Font_Weight_Type) is
   begin
      Native (Item).Widget_Set_Font_Weight
        ((case Weight is
           when Styles.Normal => Backend.Normal,
           when Styles.Bold => Backend.Bold));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Font_Weight;

   procedure Set_Minimum_Size (Item : in out Widget_Type; Width : Natural; Height : Natural := 0) is
   begin
      Native (Item).Widget_Set_Minimum_Size (Width, Height);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Minimum_Size;

   procedure Set_Expansion (Item : in out Widget_Type; Horizontal, Vertical : Boolean) is
   begin
      Native (Item).Widget_Set_Expansion (Horizontal, Vertical);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Expansion;
end NAT.GUI.Widgets;
