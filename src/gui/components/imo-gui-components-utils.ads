with Ada.Strings.Unbounded;
with IMO.Types;

package IMO.GUI.Components.Utils is
   type Action_Kind is (New_Item, Save_Item, Delete_Item);

   function Text (Value : String) return Ada.Strings.Unbounded.Unbounded_String;
   function Image (Id : IMO.Types.Id_Type) return String;
   function Image (Value : Integer) return String;
   function Date_Image (Value : IMO.Types.Time_Type) return String;
   function Parse_Date
     (Value : String; Previous : IMO.Types.Time_Type := IMO.Types.No_Time)
      return IMO.Types.Time_Type;
   function Reading_Image (Value : IMO.Types.Reading_Type) return String;
   function Parse_Reading (Value : String) return IMO.Types.Reading_Type;
   function Money_Image (Value : IMO.Types.Amount_Type) return String;
   function Parse_Money (Value : String; Allow_Negative : Boolean := False)
      return IMO.Types.Amount_Type;
   function Parse_Calendar_Date (Value : String) return IMO.Types.Time_Type;
end IMO.GUI.Components.Utils;
