with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with NAT.Net.Backend;
with NAT.Net.Connections;
with NAT.Net.Listeners;
with NAT.Web.HTTP;

package body NAT.Web.Server is

   procedure Run
     (Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean := null;
      Port : NAT.Web.Port_Type := 8088) is
      Listener : NAT.Net.Listeners.Listener_Type;
   begin
      begin
         Listener.Create (Port => NAT.Net.Backend.Port_Type (Port));
      exception
         when E : NAT.Net.Backend.Network_Error | NAT.Net.Backend.Timeout_Error =>
            raise Server_Error with "Cannot start NAT Web: " & Ada.Exceptions.Exception_Message (E);
      end;
      Ada.Text_IO.Put_Line
        ("NAT Web: http://127.0.0.1:" &
         Ada.Strings.Fixed.Trim (NAT.Web.Port_Type'Image (Port), Ada.Strings.Both) & "/");

      while Continue = null or else Continue.all loop
         declare
            Client : NAT.Net.Connections.Connection_Type;
            Request : Request_Type;
            Response : Response_Type;
            Valid : Boolean;
         begin
            -- A finite accept timeout lets the owner stop an idle server.
            begin
               Listener.Accept_Connection (Client, Timeout =>
                 (if Continue = null then 5.0 else 0.25));
            exception
               when NAT.Net.Backend.Timeout_Error => null;
               when NAT.Net.Backend.Network_Error =>
                  -- A failed accept must not dispatch a client. Back off
                  -- before retrying instead of spinning on a failing listener.
                  delay 0.05;
            end;

            if Client.Is_Open then
               HTTP.Read_Request (Client, Port, Request, Valid);
               if Valid then
                  Handler (Request, Response);
                  HTTP.Write_Response (Client, Request, Response);
               end if;
            end if;
            -- Controlled objects release the connection, including on failure.
         end;
      end loop;
      -- The listener is finalized on normal exit and on exceptions.
   end Run;
end NAT.Web.Server;
