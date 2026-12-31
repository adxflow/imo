with Ada.Command_Line;
with Ada.Streams; use Ada.Streams;
with Ada.Text_IO; use Ada.Text_IO;
with NAT.Net; use NAT.Net;
with NAT.Net.Connections; use NAT.Net.Connections;

-- Optional second argument sends a binary pattern instead of the greeting.
procedure Net_Echo_Client is
   Server_Port : constant Port_Type :=
     (if Ada.Command_Line.Argument_Count >= 1
      then Port_Type'Value (Ada.Command_Line.Argument (1)) else 8090);
   Message : constant String := "Hello NAT.Net!";
   subtype Binary_Size_Type is Natural range 0 .. 2 * 1_024 * 1_024;
   Binary_Size : constant Binary_Size_Type :=
     (if Ada.Command_Line.Argument_Count >= 2
      then Binary_Size_Type'Value (Ada.Command_Line.Argument (2)) else 0);
   Size : constant Stream_Element_Offset :=
     (if Binary_Size = 0 then Stream_Element_Offset (Message'Length)
      else Stream_Element_Offset (Binary_Size));
   Client : Connection_Type;
   Data, Reply : Data_Type (1 .. Size);
   First : Stream_Element_Offset := Reply'First;
   Last : Stream_Element_Offset;
begin
   if Binary_Size = 0 then
      for I in Message'Range loop
         Data (Stream_Element_Offset (I)) := Stream_Element (Character'Pos (Message (I)));
      end loop;
   else
      for I in Data'Range loop
         Data (I) := Stream_Element ((I - Data'First) mod 256);
      end loop;
   end if;
   Connect (Client, "localhost", Server_Port);
   Send (Client, Data);
   -- The server can detect the end of our request while its reply remains readable.
   Shutdown (Client, NAT.Net.Send);
   loop
      Receive (Client, Reply (First .. Reply'Last), Last);
      if Last < First then
         raise Network_Error with "Unexpected EOF";
      end if;
      exit when Last = Reply'Last;
      First := Last + 1;
   end loop;
   if Reply /= Data then
      raise Network_Error with "Incorrect echo";
   end if;
   if Binary_Size = 0 then
      Put_Line (Message);
   else
      Put_Line ("Binary echo OK");
   end if;
   Close (Client);
end Net_Echo_Client;
