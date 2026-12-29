with Ada.Command_Line;
with Ada.Directories;
with Ada.Streams.Stream_IO;

package body GUI.Icons is
   function Load (Name : String) return Ada.Streams.Stream_Element_Array is
      use Ada.Streams;
      package IO renames Ada.Streams.Stream_IO;
      File : IO.File_Type;
      Relative : constant String := "data/icons/" & Name & ".png";

      function Icon_Path return String is
      begin
         if Ada.Directories.Exists (Relative) then return Relative; end if;
         -- The executable normally lives in <project>/bin. Accept launches
         -- from outside the repository as well as from its root.
         return Ada.Directories.Containing_Directory
           (Ada.Directories.Containing_Directory
              (Ada.Directories.Full_Name (Ada.Command_Line.Command_Name))) & "/" & Relative;
      end Icon_Path;
   begin
      IO.Open (File, IO.In_File, Icon_Path);
      declare
         Data : Stream_Element_Array (1 .. Stream_Element_Offset (IO.Size (File)));
         Last : Stream_Element_Offset;
      begin
         IO.Read (File, Data, Last);
         IO.Close (File);
         if Last /= Data'Last or else Data'Length = 0 then
            raise IO.Data_Error with "Incomplete icon: " & Relative;
         end if;
         return Data;
      end;
   exception
      when others =>
         if IO.Is_Open (File) then IO.Close (File); end if;
         raise;
   end Load;
end GUI.Icons;
