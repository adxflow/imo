with Ada.Exceptions;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with NAT.Net.Backend;
with NAT.Web.HTTP;

package body NAT.Web.Server is

   procedure Close_Client (Item : in out Server_Type) is
   begin
      Item.Pending := False;
      Item.Client.Close;
   exception
      when NAT.Net.Backend.Network_Error => null;
   end Close_Client;

   procedure Close (Item : in out Server_Type) is
   begin
      Item.Running := False;
      Item.Handling := False;
      Close_Client (Item);
      Item.Listener.Close;
   exception
      when NAT.Net.Backend.Network_Error => null;
   end Close;

   procedure Send_Reply
     (Item : in out Server_Type; Response : Responses.Response_Type) is
   begin
      if Item.Pending then
         HTTP.Write_Response (Item.Client, Item.Method, Response);
         Close_Client (Item);
      end if;
   end Send_Reply;

   procedure Dispatch
     (Item : in out Server_Type;
      Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean) is
   begin
      while Continue = null or else Continue.all loop
         declare
            Request : Requests.Request_Type;
            Response : Responses.Response_Type;
            Valid : Boolean;
         begin
            -- A finite accept timeout lets the owner stop an idle server.
            begin
               Item.Listener.Accept_Connection (Item.Client, Timeout =>
                 (if Continue = null then 5.0 else 0.25));
            exception
               when NAT.Net.Backend.Timeout_Error => null;
               when NAT.Net.Backend.Network_Error =>
                  -- A failed accept must not dispatch a client.
                  delay 0.05;
            end;

            if Item.Client.Is_Open then
               HTTP.Read_Request (Item.Client, Item.Port, Request, Valid);
               if Valid then
                  Item.Method := Requests.Get_Method (Request);
                  Item.Pending := True;
                  Item.Handling := True;
                  Handler (Request, Response);
                  Item.Handling := False;
                  Send_Reply (Item, Response);
               end if;
            end if;
            Close_Client (Item);
         exception
            when others =>
               Item.Handling := False;
               Close_Client (Item);
               raise;
         end;
      end loop;
   end Dispatch;

   procedure Run_Nested
     (Item : in out Server_Type;
      Reply : Responses.Response_Type;
      Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : not null access function return Boolean) is
   begin
      if not Item.Running or else not Item.Handling then
         raise Server_Error with "Nested server loop requires an active handler";
      end if;
      Send_Reply (Item, Reply);
      Item.Handling := False;
      begin
         Dispatch (Item, Handler, Continue);
      exception
         when others =>
            Item.Handling := True;
            raise;
      end;
      Item.Handling := True;
   end Run_Nested;

   procedure Run
     (Item : in out Server_Type;
      Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean := null;
      Port : NAT.Web.Port_Type := 8088) is
   begin
      if Item.Running then
         raise Server_Error with "Server is already running";
      end if;
      begin
         begin
            Item.Listener.Create (Port => NAT.Net.Backend.Port_Type (Port));
         exception
            when E : NAT.Net.Backend.Network_Error | NAT.Net.Backend.Timeout_Error =>
               raise Server_Error with "Cannot start NAT Web: " & Ada.Exceptions.Exception_Message (E);
         end;
         Item.Port := Port;
         Item.Running := True;
         Ada.Text_IO.Put_Line
           ("NAT Web: http://127.0.0.1:" &
            Ada.Strings.Fixed.Trim (NAT.Web.Port_Type'Image (Port), Ada.Strings.Both) & "/");

         Dispatch (Item, Handler, Continue);
         Close (Item);
      exception
         when others =>
            Close (Item);
            raise;
      end;
   end Run;

   procedure Run
     (Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean := null;
      Port : NAT.Web.Port_Type := 8088) is
      Item : Server_Type;
   begin
      Run (Item, Handler, Continue, Port);
   end Run;
end NAT.Web.Server;
