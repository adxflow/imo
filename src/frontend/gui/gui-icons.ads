with Ada.Streams;

package GUI.Icons is
   function Load (Name : String) return Ada.Streams.Stream_Element_Array;
end GUI.Icons;
