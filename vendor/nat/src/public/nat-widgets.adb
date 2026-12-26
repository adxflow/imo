with NAT.Core.Lifetime;

package body NAT.Widgets is
   function Is_Alive (Item : Widget_Type) return Boolean is (Core.Lifetime.Is_Alive (Item'Address));
   procedure Destroy (Item : in out Widget_Type) is
   begin Core.Lifetime.Destroy (Item'Address); end Destroy;
   overriding procedure Finalize (Item : in out Widget_Type) is
   begin Destroy (Item); end Finalize;
   procedure Show (Item : in out Widget_Type) is
   begin Core.Lifetime.Show (Item'Address); end Show;
   procedure Set_Background (Item : in out Widget_Type; Color : Styles.Color_Type) is
   begin
      Core.Lifetime.Set_Background (Item'Address, Color);
   end Set_Background;
   procedure Set_Foreground (Item : in out Widget_Type; Color : Styles.Color_Type) is
   begin
      Core.Lifetime.Set_Foreground (Item'Address, Color);
   end Set_Foreground;
   procedure Set_Font_Size (Item : in out Widget_Type; Size : Positive) is
   begin
      Core.Lifetime.Set_Font_Size (Item'Address, Size);
   end Set_Font_Size;
   procedure Set_Font_Weight (Item : in out Widget_Type; Weight : Styles.Font_Weight_Type) is
   begin
      Core.Lifetime.Set_Font_Weight (Item'Address, Weight);
   end Set_Font_Weight;
   procedure Set_Native_Style (Item : in out Widget_Type; Rule : String) is
   begin
      Core.Lifetime.Set_Native_Style (Item'Address, Rule);
   end Set_Native_Style;
   procedure Set_Left_Aligned (Item : in out Widget_Type) is
   begin
      Core.Lifetime.Set_Left_Aligned (Item'Address);
   end Set_Left_Aligned;
   procedure Set_Minimum_Size (Item : in out Widget_Type; Width : Natural; Height : Natural := 0) is
   begin
      Core.Lifetime.Set_Minimum_Size (Item'Address, Width, Height);
   end Set_Minimum_Size;
end NAT.Widgets;
