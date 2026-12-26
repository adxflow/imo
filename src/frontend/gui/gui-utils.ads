with Ada.Strings.Unbounded;
with IMO.Types;

package GUI.Utils is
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
end GUI.Utils;
