with Ada.Finalization;
with NAT.Styles;
package NAT.Widgets is
   type Widget_Type is abstract new Ada.Finalization.Limited_Controlled with private;
   function Is_Alive (Item : Widget_Type) return Boolean;
   procedure Destroy (Item : in out Widget_Type) with Post => not Is_Alive (Item);
   procedure Show (Item : in out Widget_Type);
   -- Styles use native rendering; see backend limitations in README.
   procedure Set_Background (Item : in out Widget_Type; Color : Styles.Color_Type);
   procedure Set_Foreground (Item : in out Widget_Type; Color : Styles.Color_Type);
   procedure Set_Font_Size (Item : in out Widget_Type; Size : Positive);
   procedure Set_Font_Weight (Item : in out Widget_Type; Weight : Styles.Font_Weight_Type);
   -- Optional native styling: GTK declarations or complete local CSS rules.
   -- Non-GTK drivers may ignore these rules.
   procedure Set_Native_Style (Item : in out Widget_Type; Rule : String);
   procedure Set_Left_Aligned (Item : in out Widget_Type);
   procedure Set_Minimum_Size (Item : in out Widget_Type; Width : Natural; Height : Natural := 0);
private
   type Widget_Type is abstract new Ada.Finalization.Limited_Controlled with null record;
   overriding procedure Finalize (Item : in out Widget_Type);
end NAT.Widgets;
