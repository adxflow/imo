with Ada.Streams;

package IMO.GUI.Icon is
   -- Return the original encoded PNG bytes. Unknown names raise Constraint_Error.
   function Get_Icon (Name : String) return Ada.Streams.Stream_Element_Array;
end IMO.GUI.Icon;
