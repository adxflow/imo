with Ada.Strings.Unbounded;
with IMO.Types;

package GUI.Utils is
   type Action_Kind is (New_Item, Save_Item, Delete_Item);

   function Text (Value : String) return Ada.Strings.Unbounded.Unbounded_String;
   function Image (Id : IMO.Types.Id_Type) return String;
   function Image (Value : Integer) return String;
end GUI.Utils;
