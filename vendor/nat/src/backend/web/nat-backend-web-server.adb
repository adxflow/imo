with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with GNAT.Sockets; use GNAT.Sockets;

package body NAT.Backend.Web.Server is
   Port : constant Port_Type := 8088;

   procedure Run
     (Handler : not null access function
        (Request : HTTP.Request_Type) return String;
      Continue : not null access function return Boolean) is
      Listener, Client : Socket_Type := No_Socket;
      Address : Sock_Addr_Type;

      procedure Close_Client is
      begin
         if Client /= No_Socket then
            Close_Socket (Client);
            Client := No_Socket;
         end if;
      exception
         when Socket_Error => Client := No_Socket;
      end Close_Client;

   begin
      begin
         Create_Socket (Listener);
         Set_Socket_Option (Listener, Socket_Level, (Reuse_Address, True));
         Address := (Family => Family_Inet, Addr => Inet_Addr ("127.0.0.1"), Port => Port);
         Bind_Socket (Listener, Address);
         Listen_Socket (Listener);
      exception
         when E : Socket_Error =>
            raise Backend_Error with "Cannot start NAT Web: " & Ada.Exceptions.Exception_Message (E);
      end;
      Ada.Text_IO.Put_Line
        ("NAT Web: http://127.0.0.1:" &
         Ada.Strings.Fixed.Trim (Port_Type'Image (Port), Ada.Strings.Both) & "/");
      while Continue.all loop
         begin
            Accept_Socket (Listener, Client, Address);
            Set_Socket_Option (Client, Socket_Level, (Receive_Timeout, 3.0));
            Set_Socket_Option (Client, Socket_Level, (Send_Timeout, 3.0));
         exception
            when Socket_Error => Close_Client;
         end;
         if Client /= No_Socket then
            HTTP.Serve (Client, Port, Handler);
            Close_Client;
         end if;
      end loop;
      Close_Socket (Listener);
   exception
      when others =>
         Close_Client;
         if Listener /= No_Socket then
            begin
               Close_Socket (Listener);
            exception
               when Socket_Error => null;
            end;
         end if;
         raise;
   end Run;
end NAT.Backend.Web.Server;
