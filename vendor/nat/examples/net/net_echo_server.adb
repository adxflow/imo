with Ada.Command_Line;
with Ada.Streams; use Ada.Streams;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO; use Ada.Text_IO;
with NAT.Net.Backend;
with NAT.Net.Connections; use NAT.Net.Connections;
with NAT.Net.Listeners; use NAT.Net.Listeners;

-- A raw TCP echo protocol. Only loopback is bound, not an HTTP server.
-- Optional arguments: local port (0 selects one), connection count (0 = unlimited).
procedure Net_Echo_Server is
   package Net renames NAT.Net.Backend;
   Port : constant Net.Port_Type :=
     (if Ada.Command_Line.Argument_Count >= 1
      then Net.Port_Type'Value (Ada.Command_Line.Argument (1)) else 8090);
   Limit : constant Natural :=
     (if Ada.Command_Line.Argument_Count >= 2
      then Natural'Value (Ada.Command_Line.Argument (2)) else 0);
   Server : Listener_Type;
   Count : Natural := 0;
begin
   Create (Server, Port);
   Put_Line ("PORT:" & Ada.Strings.Fixed.Trim (Net.Port_Type'Image (Get_Port (Server)), Both));
   Flush;

   while Limit = 0 or else Count < Limit loop
      declare
         Client : Connection_Type;
         Buffer : Net.Data_Type (1 .. 4_096);
         Last : Stream_Element_Offset;
      begin
         begin
            Accept_Connection (Server, Client, Timeout => 5.0);
         exception
            when Net.Timeout_Error => null;
         end;
         if Is_Open (Client) then
            Count := Count + 1;
            begin
               loop
                  Receive (Client, Buffer, Last, Timeout => 5.0);
                  exit when Last < Buffer'First;
                  Send (Client, Buffer (Buffer'First .. Last), Timeout => 5.0);
               end loop;
            exception
               when Net.Network_Error | Net.Timeout_Error => null; -- End just this client.
            end;
            Close (Client);
         end if;
      end;
   end loop;
   Close (Server);
end Net_Echo_Server;
