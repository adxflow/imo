package NAT.GUI.Styles is
   type Color_Component is range 0 .. 255;
   type Color_Type is record
      Red   : Color_Component;
      Green : Color_Component;
      Blue  : Color_Component;
   end record;
   type Font_Weight_Type is (Normal, Bold);
   type Text_Alignment_Type is (Left, Center, Right);
end NAT.GUI.Styles;
