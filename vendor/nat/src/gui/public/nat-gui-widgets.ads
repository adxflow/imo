with Ada.Finalization;
with NAT.GUI.Styles;
package NAT.GUI.Widgets is
   type Widget_Type is abstract new Ada.Finalization.Limited_Controlled with private;
   function Is_Alive (Item : Widget_Type) return Boolean;
   procedure Destroy (Item : in out Widget_Type) with Post => not Is_Alive (Item);
   procedure Show (Item : in out Widget_Type);
   -- Styles use native rendering; see backend limitations in README.
   procedure Set_Background (Item : in out Widget_Type; Color : Styles.Color_Type);
   procedure Set_Foreground (Item : in out Widget_Type; Color : Styles.Color_Type);
   procedure Set_Font_Size (Item : in out Widget_Type; Size : Positive);
   procedure Set_Font_Weight (Item : in out Widget_Type; Weight : Styles.Font_Weight_Type);
   -- Zero requests the native default for that dimension.
   procedure Set_Minimum_Size (Item : in out Widget_Type; Width : Natural; Height : Natural := 0);
   -- Override the parent layout's default growth on each axis.
   -- Native minimum sizes still apply; top-level windows and tab pages
   -- are sized by their native owner instead.
   procedure Set_Expansion (Item : in out Widget_Type; Horizontal, Vertical : Boolean);
private
   type Widget_Type is abstract new Managed_Object_Type with null record;
   overriding procedure Finalize (Item : in out Widget_Type);
end NAT.GUI.Widgets;
