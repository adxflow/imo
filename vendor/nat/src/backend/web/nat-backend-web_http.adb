with Ada.Characters.Latin_1;
with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with GNAT.Sockets; use GNAT.Sockets;

package body NAT.Backend.Web_HTTP is
   Port : constant Port_Type := 8088;
   Origin_IP : constant String := "http://127.0.0.1:8088";
   Origin_Name : constant String := "http://localhost:8088";
   CRLF : constant String := Ada.Characters.Latin_1.CR & Ada.Characters.Latin_1.LF;

   type Reply (R : EWS.HTTP.Request_P) is new EWS.HTTP.Response (R) with record
      Body_Text : Unbounded_String;
      Status : Unbounded_String := To_Unbounded_String ("200 OK");
   end record;

   overriding function Response_Kind (This : Reply) return String;
   overriding function Content_Type (This : Reply) return String;
   overriding function Content (This : Reply) return String;
   overriding function Cacheable (This : Reply) return Boolean;
   overriding function Headers (This : Reply) return String;

   overriding function Response_Kind (This : Reply) return String is
     (To_String (This.Status));
   overriding function Content_Type (This : Reply) return String is
      pragma Unreferenced (This);
   begin
      return "text/html; charset=utf-8";
   end Content_Type;
   overriding function Content (This : Reply) return String is
     (To_String (This.Body_Text));
   overriding function Cacheable (This : Reply) return Boolean is
      pragma Unreferenced (This);
   begin
      return False;
   end Cacheable;
   overriding function Headers (This : Reply) return String is
     (EWS.HTTP.Headers (EWS.HTTP.Response (This))
      & "Connection: close" & CRLF
      & "Cache-Control: no-store" & CRLF
      & "X-Frame-Options: DENY" & CRLF
      & "X-Content-Type-Options: nosniff" & CRLF
      & "Content-Security-Policy: default-src 'none'; script-src 'unsafe-inline'; "
      & "style-src 'unsafe-inline'; img-src data:; form-action 'self'; frame-ancestors 'none'" & CRLF);

   -- Decode '+' before percent escapes, so a literal %2B stays '+'.
   -- EWS.Get_Property applies these operations in the opposite order.
   function Form_Value (Request : EWS.HTTP.Request; Name : String) return String is
      Content_Length : constant String := EWS.HTTP.Get_Field ("Content-Length", Request);

      function Hex (C : Character) return Natural is
      begin
         case C is
            when '0' .. '9' => return Character'Pos (C) - Character'Pos ('0');
            when 'a' .. 'f' => return 10 + Character'Pos (C) - Character'Pos ('a');
            when 'A' .. 'F' => return 10 + Character'Pos (C) - Character'Pos ('A');
            when others => raise Constraint_Error with "Invalid percent escape";
         end case;
      end Hex;

      function Decode (Value : String) return String is
         Result : Unbounded_String;
         I : Integer := Value'First;
      begin
         while I <= Value'Last loop
            case Value (I) is
               when '+' => Append (Result, ' ');
               when '%' =>
                  if I + 2 > Value'Last then raise Constraint_Error; end if;
                  Append (Result, Character'Val (16 * Hex (Value (I + 1)) + Hex (Value (I + 2))));
                  I := I + 2;
               when others => Append (Result, Value (I));
            end case;
            I := I + 1;
         end loop;
         return To_String (Result);
      end Decode;
   begin
      if Content_Length = "" or else Natural'Value (Content_Length) = 0 then return ""; end if;
      declare
         Data : constant String := EWS.HTTP.Get_Body (Request);
         First : Integer := Data'First;
         Last, Equal : Integer;
      begin
         while First <= Data'Last loop
            Last := First;
            while Last <= Data'Last and then Data (Last) /= '&' loop
               Last := Last + 1;
            end loop;
            Equal := First;
            while Equal < Last and then Data (Equal) /= '=' loop
               Equal := Equal + 1;
            end loop;
            if Equal < Last and then Data (First .. Equal - 1) = Name then
               return Decode (Data (Equal + 1 .. Last - 1));
            end if;
            First := Last + 1;
         end loop;
      end;
      return "";
   end Form_Value;

   procedure Run
     (Page : not null access function (Request : EWS.HTTP.Request_P) return String;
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

      procedure Serve_Client is
         Request : aliased EWS.HTTP.Request;
         Terminated : Boolean;
      begin
         -- EWS owns request decoding and response framing. The request and
         -- response are both local to this call; no borrowed access escapes.
         begin
            EWS.HTTP.Initialize (Request, Client, Terminated);
         exception
            when others => return; -- malformed or incomplete local request
         end;
         if Terminated then return; end if;
         declare
            R : Reply (Request'Unchecked_Access);
            Host : constant String := EWS.HTTP.Get_Field ("Host", Request);
            Origin : constant String := EWS.HTTP.Get_Field ("Origin", Request);
            Method : constant String := EWS.HTTP.Get_Method (Request);
            URL : constant String := EWS.HTTP.Get_URL (Request);
         begin
            if Host /= "127.0.0.1:8088" and then Host /= "localhost:8088" then
               R.Status := To_Unbounded_String ("403 Forbidden");
               R.Body_Text := To_Unbounded_String ("Local origin required.");
            elsif Method = "POST" and then
              ((Host = "127.0.0.1:8088" and then Origin /= Origin_IP) or else
               (Host = "localhost:8088" and then Origin /= Origin_Name))
            then
               R.Status := To_Unbounded_String ("403 Forbidden");
               R.Body_Text := To_Unbounded_String ("Same-origin POST required.");
            elsif (Method = "GET" and then URL = "/")
              or else (Method = "POST" and then URL = "/event")
            then
               R.Body_Text := To_Unbounded_String (Page (Request'Unchecked_Access));
            else
               R.Status := To_Unbounded_String ("404 Not Found");
               R.Body_Text := To_Unbounded_String ("Not found.");
            end if;
            begin
               EWS.HTTP.Respond (R, Client);
            exception
               when Socket_Error => null; -- client went away after the callback
            end;
         end;
      end Serve_Client;
   begin
      begin
         Create_Socket (Listener);
         Set_Socket_Option (Listener, Socket_Level, (Reuse_Address, True));
         -- EWS.Server.Serve binds Any_Inet_Addr. Deliberately do not use it:
         -- the test application must never listen on the LAN.
         Address := (Family => Family_Inet, Addr => Inet_Addr ("127.0.0.1"), Port => Port);
         Bind_Socket (Listener, Address);
         Listen_Socket (Listener);
      exception
         when E : Socket_Error =>
            raise Backend_Error with "Cannot start NAT Web: " & Ada.Exceptions.Exception_Message (E);
      end;
      Ada.Text_IO.Put_Line ("NAT Web: http://127.0.0.1:8088/");
      while Continue.all loop
         begin
            Accept_Socket (Listener, Client, Address);
            Set_Socket_Option (Client, Socket_Level, (Receive_Timeout, 3.0));
            Set_Socket_Option (Client, Socket_Level, (Send_Timeout, 3.0));
         exception
            when Socket_Error => Close_Client;
         end;
         -- Only transport failures are handled above. Application callback
         -- exceptions must propagate back out of NAT.Application.Run.
         if Client /= No_Socket then
            Serve_Client;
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
end NAT.Backend.Web_HTTP;
