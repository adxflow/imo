with Ada.Streams;

package Test_PNG_Data is
   -- A fully encoded, one-pixel RGBA PNG; no external file dependency.
   PNG : constant Ada.Streams.Stream_Element_Array (1 .. 70) :=
     (137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68,
      82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31,
      21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, 120, 156, 99, 248,
      207, 192, 208, 0, 0, 4, 129, 1, 128, 44, 85, 206, 176, 0, 0,
      0, 0, 73, 69, 78, 68, 174, 66, 96, 130);
   Empty : constant Ada.Streams.Stream_Element_Array (1 .. 0) := (others => 0);
end Test_PNG_Data;
