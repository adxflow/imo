with Ada.Characters.Handling;
with Ada.Characters.Latin_1;
with Ada.Exceptions;
with Ada.Real_Time; use Ada.Real_Time;
with Ada.Streams; use Ada.Streams;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with GNAT.Sockets; use GNAT.Sockets;

package body NAT.Backend.Web.HTTP is
   Port : constant Port_Type := 8088;
   Origin_IP : constant String := "http://127.0.0.1:8088";
   Origin_Name : constant String := "http://localhost:8088";
   CRLF : constant String :=
     Ada.Characters.Latin_1.CR & Ada.Characters.Latin_1.LF;
   Max_Header : constant := 16 * 1024;
   Max_Body : constant := 256 * 1024;
   HTTP_Error, Peer_Closed : exception;

   function Get_Method (Request : Request_Type) return Method_Type is
     (Request.Method);
   function Get_Path (Request : Request_Type) return String is
     (To_String (Request.Path));

   function Form_Value (Request : Request_Type; Name : String) return String is
   begin
      if Request.Fields.Contains (Name) then
         return Request.Fields.Element (Name);
      end if;
      return "";
   end Form_Value;

   function Decimal_Image (Value : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (Value), Both));

   function Hex (C : Character) return Natural is
   begin
      case C is
         when '0' .. '9' => return Character'Pos (C) - Character'Pos ('0');
         when 'a' .. 'f' => return 10 + Character'Pos (C) - Character'Pos ('a');
         when 'A' .. 'F' => return 10 + Character'Pos (C) - Character'Pos ('A');
         when others => raise HTTP_Error with "400 Bad Request";
      end case;
   end Hex;

   function Decode (Value : String) return String is
      Result : Unbounded_String;
      I : Integer := Value'First;
      C : Character;
   begin
      while I <= Value'Last loop
         case Value (I) is
            when '+' => C := ' ';
            when '%' =>
               if I + 2 > Value'Last then raise HTTP_Error with "400 Bad Request"; end if;
               C := Character'Val (16 * Hex (Value (I + 1)) + Hex (Value (I + 2)));
               I := I + 2;
            when others => C := Value (I);
         end case;
         if C = Character'Val (0) then raise HTTP_Error with "400 Bad Request"; end if;
         Append (Result, C);
         I := I + 1;
      end loop;
      return To_String (Result);
   end Decode;

   procedure Parse_Form (Request : in out Request_Type; Data : String) is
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
         if Equal = First or else Equal = Last then raise HTTP_Error with "400 Bad Request"; end if;
         declare
            Name : constant String := Decode (Data (First .. Equal - 1));
            Value : constant String := Decode (Data (Equal + 1 .. Last - 1));
         begin
            if Request.Fields.Contains (Name) then raise HTTP_Error with "400 Bad Request"; end if;
            Request.Fields.Insert (Name, Value);
         end;
         First := Last + 1;
      end loop;
   end Parse_Form;

   -- Strict decimal Content-Length, bounded before allocating/reading a body.
   function Body_Length (Value : String) return Natural is
      Result : Natural := 0;
      Digit : Natural;
   begin
      if Value'Length = 0 then raise HTTP_Error with "400 Bad Request"; end if;
      for C of Value loop
         if C not in '0' .. '9' then raise HTTP_Error with "400 Bad Request"; end if;
         Digit := Character'Pos (C) - Character'Pos ('0');
         if Result > (Max_Body - Digit) / 10 then
            raise HTTP_Error with "413 Content Too Large";
         end if;
         Result := Result * 10 + Digit;
      end loop;
      return Result;
   end Body_Length;

   function Token_Char (C : Character) return Boolean is
     (C in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' |
       '!' | '#' | '$' | '%' | '&' | ''' | '*' | '+' | '-' | '.' |
       '^' | '_' | '`' | '|' | '~');

   function Trim_Header (Value : String) return String is
      First : Integer := Value'First;
      Last : Integer := Value'Last;
      HT : constant Character := Ada.Characters.Latin_1.HT;
   begin
      while First <= Last and then Value (First) in ' ' | HT loop
         First := First + 1;
      end loop;
      while Last >= First and then Value (Last) in ' ' | HT loop
         Last := Last - 1;
      end loop;
      return Value (First .. Last);
   end Trim_Header;

   procedure Read_Request (Client : Socket_Type; Request : out Request_Type) is
      Buffer : Unbounded_String;
      Deadline : constant Time := Clock + Seconds (5);
      Boundary : Natural := 0;
      Count : Natural := 0;
      Host, Origin, Media : Unbounded_String;
      Has_Host, Has_Origin, Has_Media, Has_Length : Boolean := False;

      procedure Read_More is
         Data : Stream_Element_Array (1 .. 4096);
         Last : Stream_Element_Offset;
      begin
         if Clock >= Deadline then raise HTTP_Error with "408 Request Timeout"; end if;
         Receive_Socket (Client, Data, Last);
         if Last < Data'First then raise Peer_Closed; end if;
         declare
            Chunk : String (1 .. Natural (Last - Data'First + 1));
         begin
            for I in Chunk'Range loop
               Chunk (I) := Character'Val (Data (Data'First + Stream_Element_Offset (I - 1)));
            end loop;
            Append (Buffer, Chunk);
         end;
      end Read_More;

      procedure Parse_Request_Line (Line : String) is
         First_Space : constant Natural := Ada.Strings.Fixed.Index (Line, " ");
         Second_Space : Natural;
      begin
         if First_Space = 0 or else First_Space = Line'Last then
            raise HTTP_Error with "400 Bad Request";
         end if;
         Second_Space := Ada.Strings.Fixed.Index (Line, " ", From => First_Space + 1);
         if Second_Space <= First_Space + 1 or else Second_Space = Line'Last then
            raise HTTP_Error with "400 Bad Request";
         end if;
         declare
            Verb : constant String := Line (Line'First .. First_Space - 1);
            Target : constant String := Line (First_Space + 1 .. Second_Space - 1);
            Version : constant String := Line (Second_Space + 1 .. Line'Last);
         begin
            if Version /= "HTTP/1.1" and then Version /= "HTTP/1.0" then
               raise HTTP_Error with "400 Bad Request";
            end if;
            for C of Target loop
               if Character'Pos (C) <= 32 or else Character'Pos (C) >= 127 then
                  raise HTTP_Error with "400 Bad Request";
               end if;
            end loop;
            if Target (Target'First) /= '/' then raise HTTP_Error with "400 Bad Request"; end if;
            if Verb = "GET" then Request.Method := GET;
            elsif Verb = "POST" then Request.Method := POST;
            else raise HTTP_Error with "405 Method Not Allowed";
            end if;
            Request.Path := To_Unbounded_String (Target);
         end;
      end Parse_Request_Line;

      procedure Parse_Header (Line : String) is
         Colon : constant Natural := Ada.Strings.Fixed.Index (Line, ":");

         procedure Set_Once (Dest : in out Unbounded_String; Seen : in out Boolean; Value : String) is
         begin
            if Seen then raise HTTP_Error with "400 Bad Request"; end if;
            Dest := To_Unbounded_String (Value);
            Seen := True;
         end Set_Once;
      begin
         if Colon <= Line'First then raise HTTP_Error with "400 Bad Request"; end if;
         for C of Line (Line'First .. Colon - 1) loop
            if not Token_Char (C) then raise HTTP_Error with "400 Bad Request"; end if;
         end loop;
         for C of Line (Colon + 1 .. Line'Last) loop
            if (Character'Pos (C) < 32 and then C /= Ada.Characters.Latin_1.HT)
              or else Character'Pos (C) = 127
            then
               raise HTTP_Error with "400 Bad Request";
            end if;
         end loop;
         declare
            Name : constant String :=
              Ada.Characters.Handling.To_Lower (Line (Line'First .. Colon - 1));
            Value : constant String := Trim_Header (Line (Colon + 1 .. Line'Last));
         begin
            if Name = "host" then Set_Once (Host, Has_Host, Value);
            elsif Name = "origin" then Set_Once (Origin, Has_Origin, Value);
            elsif Name = "content-type" then Set_Once (Media, Has_Media, Value);
            elsif Name = "content-length" then
               if Has_Length then raise HTTP_Error with "400 Bad Request"; end if;
               Count := Body_Length (Value);
               Has_Length := True;
            elsif Name = "transfer-encoding" or else Name = "content-encoding" then
               -- Our transport supports only one uncompressed, fixed-length request.
               raise HTTP_Error with "400 Bad Request";
            elsif Name = "expect" then
               raise HTTP_Error with "417 Expectation Failed";
            end if;
         end;
      end Parse_Header;
   begin
      Request := (others => <>);
      loop
         Boundary := Index (Buffer, CRLF & CRLF);
         exit when Boundary /= 0;
         if Length (Buffer) >= Max_Header then raise HTTP_Error with "431 Request Header Fields Too Large"; end if;
         Read_More;
      end loop;
      if Boundary + 3 > Max_Header then raise HTTP_Error with "431 Request Header Fields Too Large"; end if;

      declare
         Head : constant String := Slice (Buffer, 1, Boundary + 1);
         First_End : constant Natural := Ada.Strings.Fixed.Index (Head, CRLF);
         First : Integer := First_End + 2;
         Last : Natural;
      begin
         if First_End <= Head'First then raise HTTP_Error with "400 Bad Request"; end if;
         Parse_Request_Line (Head (Head'First .. First_End - 1));
         while First <= Boundary loop
            Last := Ada.Strings.Fixed.Index (Head, CRLF, From => First);
            if Last = 0 then raise HTTP_Error with "400 Bad Request"; end if;
            Parse_Header (Head (First .. Last - 1));
            First := Last + 2;
         end loop;
      end;

      if not Has_Host or else (Host /= "127.0.0.1:8088" and then Host /= "localhost:8088") then
         raise HTTP_Error with "403 Forbidden";
      end if;
      if Request.Method = POST then
         if not Has_Origin or else
           (Host = "127.0.0.1:8088" and then Origin /= Origin_IP) or else
           (Host = "localhost:8088" and then Origin /= Origin_Name)
         then raise HTTP_Error with "403 Forbidden"; end if;
         if not Has_Length then raise HTTP_Error with "411 Length Required"; end if;
         declare
            Value : constant String := Ada.Characters.Handling.To_Lower (To_String (Media));
            Semicolon : constant Natural := Ada.Strings.Fixed.Index (Value, ";");
            Last : constant Natural := (if Semicolon = 0 then Value'Last else Semicolon - 1);
         begin
            if not Has_Media or else Trim_Header (Value (Value'First .. Last)) /=
              "application/x-www-form-urlencoded"
            then raise HTTP_Error with "415 Unsupported Media Type"; end if;
         end;
         if Request.Path /= "/event" then raise HTTP_Error with "404 Not Found"; end if;
      else
         if Count /= 0 then raise HTTP_Error with "400 Bad Request"; end if;
         if Request.Path /= "/" then raise HTTP_Error with "404 Not Found"; end if;
      end if;

      Delete (Buffer, 1, Boundary + 3);
      while Length (Buffer) < Count loop
         Read_More;
      end loop;
      if Length (Buffer) /= Count then raise HTTP_Error with "400 Bad Request"; end if;
      if Request.Method = POST then Parse_Form (Request, To_String (Buffer)); end if;
   end Read_Request;

   -- Send all bytes, including when a socket write returns only part of a chunk.
   procedure Send_All (Client : Socket_Type; Text : String) is
      Data : Stream_Element_Array (1 .. 4096);
      First : Integer := Text'First;
      N : Natural;
      Sent, Last : Stream_Element_Offset;
   begin
      while First <= Text'Last loop
         N := Natural'Min (Data'Length, Text'Last - First + 1);
         for I in 1 .. N loop
            Data (Stream_Element_Offset (I)) := Stream_Element (Character'Pos (Text (First + I - 1)));
         end loop;
         Sent := Data'First;
         while Sent <= Stream_Element_Offset (N) loop
            Send_Socket (Client, Data (Sent .. Stream_Element_Offset (N)), Last);
            if Last < Sent then raise Peer_Closed; end if;
            Sent := Last + 1;
         end loop;
         First := First + N;
      end loop;
   end Send_All;

   procedure Respond (Client : Socket_Type; Status, Content : String) is
   begin
      Send_All (Client,
        "HTTP/1.1 " & Status & CRLF &
        "Content-Type: text/html; charset=utf-8" & CRLF &
        "Content-Length: " & Decimal_Image (Content'Length) & CRLF &
        "Connection: close" & CRLF &
        "Cache-Control: no-store" & CRLF &
        "X-Frame-Options: DENY" & CRLF &
        "X-Content-Type-Options: nosniff" & CRLF &
        "Content-Security-Policy: default-src 'none'; script-src 'unsafe-inline'; " &
        "style-src 'unsafe-inline'; img-src data:; form-action 'self'; frame-ancestors 'none'" & CRLF &
        (if Status = "405 Method Not Allowed" then "Allow: GET, POST" & CRLF else "") & CRLF);
      Send_All (Client, Content);
   exception
      when Socket_Error | Peer_Closed => null; -- client went away
   end Respond;

   procedure Run
     (Page : not null access function (Request : Request_Type) return String;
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
         Request : Request_Type;
      begin
         begin
            Read_Request (Client, Request);
         exception
            when E : HTTP_Error =>
               declare
                  Status : constant String := Ada.Exceptions.Exception_Message (E);
               begin
                  Respond (Client, Status, Status);
               end;
               return;
            when Socket_Error | Peer_Closed => return;
         end;
         -- Never catch an application exception as a transport failure.
         Respond (Client, "200 OK", Page (Request));
      end Serve_Client;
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
      Ada.Text_IO.Put_Line ("NAT Web: http://127.0.0.1:8088/");
      while Continue.all loop
         begin
            Accept_Socket (Listener, Client, Address);
            Set_Socket_Option (Client, Socket_Level, (Receive_Timeout, 3.0));
            Set_Socket_Option (Client, Socket_Level, (Send_Timeout, 3.0));
         exception
            when Socket_Error => Close_Client;
         end;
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
end NAT.Backend.Web.HTTP;
