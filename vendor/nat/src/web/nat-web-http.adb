with Ada.Characters.Handling;
with Ada.Characters.Latin_1;
with Ada.Exceptions;
with Ada.Real_Time; use Ada.Real_Time;
with Ada.Streams; use Ada.Streams;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.Net.Backend;

package body NAT.Web.HTTP is
   function Valid_Header_Name (Name : String) return Boolean is
   begin
      if Name'Length = 0 then return False; end if;
      for C of Name loop
         if C not in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' |
           '!' | '#' | '$' | '%' | '&' | ''' | '*' | '+' | '-' | '.' |
           '^' | '_' | '`' | '|' | '~'
         then return False; end if;
      end loop;
      return True;
   end Valid_Header_Name;

   function Valid_Header_Value (Value : String) return Boolean is
   begin
      for C of Value loop
         if (Character'Pos (C) < 32 and then C /= Ada.Characters.Latin_1.HT)
           or else Character'Pos (C) = 127
         then return False; end if;
      end loop;
      return True;
   end Valid_Header_Value;

   function Value_Of (Data : String_Maps.Map; Name : String) return String is
   begin
      if Data.Contains (Name) then return Data.Element (Name); end if;
      return "";
   end Value_Of;

   CRLF : constant String :=
     Ada.Characters.Latin_1.CR & Ada.Characters.Latin_1.LF;
   Max_Header : constant := 16 * 1024;
   Max_Body : constant := 256 * 1024;
   HTTP_Error, Peer_Closed : exception;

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

   procedure Parse_Parameters (Fields : in out String_Maps.Map; Data : String) is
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
            if Fields.Contains (Name) then raise HTTP_Error with "400 Bad Request"; end if;
            Fields.Insert (Name, Value);
         end;
         First := Last + 1;
      end loop;
   end Parse_Parameters;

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

   procedure Parse_Request
     (Client : in out NAT.Net.Connections.Connection_Type;
      Port : NAT.Web.Port_Type; Request : out Request_Type) is
      Host_IP : constant String := "127.0.0.1:" & Decimal_Image (Natural (Port));
      Host_Name : constant String := "localhost:" & Decimal_Image (Natural (Port));
      Origin_IP : constant String := "http://" &
        (if Port = 80 then "127.0.0.1" else Host_IP);
      Origin_Name : constant String := "http://" &
        (if Port = 80 then "localhost" else Host_Name);
      Buffer : Unbounded_String;
      Deadline : constant Time := Clock + Seconds (5);
      Boundary : Natural := 0;
      Count : Natural := 0;
      Has_Length : Boolean := False;

      procedure Read_More is
         Data : Stream_Element_Array (1 .. 4096);
         Last : Stream_Element_Offset;
         Now : constant Time := Clock;
      begin
         if Now >= Deadline then raise HTTP_Error with "408 Request Timeout"; end if;
         Client.Receive (Data, Last, Timeout =>
           Duration'Max (0.001,
             Duration'Min (3.0, To_Duration (Deadline - Now))));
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
            Question : constant Natural := Ada.Strings.Fixed.Index (Target, "?");
         begin
            if Version /= "HTTP/1.1" and then Version /= "HTTP/1.0" then
               raise HTTP_Error with "400 Bad Request";
            end if;
            for C of Target loop
               if Character'Pos (C) <= 32 or else Character'Pos (C) >= 127 or else C = '#' then
                  raise HTTP_Error with "400 Bad Request";
               end if;
            end loop;
            if Target (Target'First) /= '/' then raise HTTP_Error with "400 Bad Request"; end if;
            if Verb = "GET" then Request.Method := GET;
            elsif Verb = "POST" then Request.Method := POST;
            elsif Verb = "PUT" then Request.Method := PUT;
            elsif Verb = "PATCH" then Request.Method := PATCH;
            elsif Verb = "DELETE" then Request.Method := DELETE;
            elsif Verb = "HEAD" then Request.Method := HEAD;
            elsif Verb = "OPTIONS" then Request.Method := OPTIONS;
            else raise HTTP_Error with "405 Method Not Allowed";
            end if;
            Request.Target := To_Unbounded_String (Target);
            if Question = 0 then
               Request.Path := Request.Target;
            else
               Request.Path := To_Unbounded_String (Target (Target'First .. Question - 1));
               Parse_Parameters (Request.Query, Target (Question + 1 .. Target'Last));
            end if;
         end;
      end Parse_Request_Line;

      procedure Parse_Header (Line : String) is
         Colon : constant Natural := Ada.Strings.Fixed.Index (Line, ":");

      begin
         if Colon <= Line'First then raise HTTP_Error with "400 Bad Request"; end if;
         if not Valid_Header_Name (Line (Line'First .. Colon - 1))
           or else not Valid_Header_Value (Line (Colon + 1 .. Line'Last))
         then raise HTTP_Error with "400 Bad Request"; end if;
         declare
            Name : constant String :=
              Ada.Characters.Handling.To_Lower (Line (Line'First .. Colon - 1));
            Value : constant String := Trim_Header (Line (Colon + 1 .. Line'Last));
         begin
            if Request.Headers.Contains (Name) then
               raise HTTP_Error with "400 Bad Request";
            end if;
            Request.Headers.Insert (Name, Value);
            if Name = "content-length" then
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

      declare
         Host : constant String := Value_Of (Request.Headers, "host");
         Origin : constant String := Value_Of (Request.Headers, "origin");
         Media : constant String :=
           Ada.Characters.Handling.To_Lower (Value_Of (Request.Headers, "content-type"));
         Semicolon : constant Natural := Ada.Strings.Fixed.Index (Media, ";");
         Last : constant Natural := (if Semicolon = 0 then Media'Last else Semicolon - 1);
      begin
         if Host /= Host_IP and then Host /= Host_Name and then
           not (Port = 80 and then Host in "127.0.0.1" | "localhost")
         then
            raise HTTP_Error with "403 Forbidden";
         end if;
         -- Non-browser HTTP clients need no Origin. If a browser supplies
         -- one, it must match the loopback authority. GUI POSTs additionally
         -- require its presence in the GUI handler.
         if Request.Headers.Contains ("origin") and then
           (((Host = Host_IP or else Host = "127.0.0.1") and then Origin /= Origin_IP) or else
            ((Host = Host_Name or else Host = "localhost") and then Origin /= Origin_Name))
         then raise HTTP_Error with "403 Forbidden"; end if;
         Request.Media_Type := To_Unbounded_String (Trim_Header (Media (Media'First .. Last)));
      end;
      if Request.Method = POST and then not Has_Length then
         raise HTTP_Error with "411 Length Required";
      elsif Request.Method in GET | HEAD and then Count /= 0 then
         raise HTTP_Error with "400 Bad Request";
      end if;

      Delete (Buffer, 1, Boundary + 3);
      while Length (Buffer) < Count loop
         Read_More;
      end loop;
      if Length (Buffer) /= Count then raise HTTP_Error with "400 Bad Request"; end if;
      Request.Content := Buffer;
      if Request.Media_Type = "application/x-www-form-urlencoded" then
         Parse_Parameters (Request.Form, To_String (Buffer));
      end if;
   end Parse_Request;

   -- Convert byte strings in bounded chunks; NAT.Net handles partial writes.
   procedure Send_All
     (Client : in out NAT.Net.Connections.Connection_Type; Text : String) is
      Data : Stream_Element_Array (1 .. 4096);
      First : Integer := Text'First;
      N : Natural;
   begin
      while First <= Text'Last loop
         N := Natural'Min (Data'Length, Text'Last - First + 1);
         for I in 1 .. N loop
            Data (Stream_Element_Offset (I)) := Stream_Element (Character'Pos (Text (First + I - 1)));
         end loop;
         Client.Send (Data (1 .. Stream_Element_Offset (N)), Timeout => 3.0);
         First := First + N;
      end loop;
   end Send_All;

   function Reason (Status : Status_Type) return String is
   begin
      case Status is
         when 200 => return "OK";
         when 201 => return "Created";
         when 202 => return "Accepted";
         when 204 => return "No Content";
         when 301 => return "Moved Permanently";
         when 302 => return "Found";
         when 303 => return "See Other";
         when 304 => return "Not Modified";
         when 307 => return "Temporary Redirect";
         when 308 => return "Permanent Redirect";
         when 400 => return "Bad Request";
         when 401 => return "Unauthorized";
         when 403 => return "Forbidden";
         when 404 => return "Not Found";
         when 405 => return "Method Not Allowed";
         when 408 => return "Request Timeout";
         when 409 => return "Conflict";
         when 411 => return "Length Required";
         when 413 => return "Content Too Large";
         when 415 => return "Unsupported Media Type";
         when 417 => return "Expectation Failed";
         when 422 => return "Unprocessable Content";
         when 431 => return "Request Header Fields Too Large";
         when 500 => return "Internal Server Error";
         when 503 => return "Service Unavailable";
         when others => return "Status";
      end case;
   end Reason;

   procedure Write_Response
     (Client   : in out NAT.Net.Connections.Connection_Type;
      Request  : Request_Type;
      Response : Response_Type) is
      Headers : String_Maps.Map := Response.Headers;
      Response_Head : Unbounded_String;
      No_Content : constant Boolean := Response.Status in 204 | 304;

      procedure Default_Header (Name, Value : String) is
      begin
         if not Headers.Contains (Name) then Headers.Insert (Name, Value); end if;
      end Default_Header;
   begin
      Default_Header ("cache-control", "no-store");
      Default_Header ("x-frame-options", "DENY");
      Default_Header ("x-content-type-options", "nosniff");
      Default_Header ("content-security-policy",
        "default-src 'none'; script-src 'unsafe-inline'; " &
        "style-src 'unsafe-inline'; img-src data:; form-action 'self'; frame-ancestors 'none'");
      Append (Response_Head, "HTTP/1.1 " & Decimal_Image (Natural (Response.Status)) &
        " " & Reason (Response.Status) & CRLF);
      Append (Response_Head, "Connection: close" & CRLF);
      if not No_Content then
         Append (Response_Head, "Content-Type: " & To_String (Response.Media_Type) & CRLF);
         Append (Response_Head, "Content-Length: " & Decimal_Image (Length (Response.Content)) & CRLF);
      end if;
      for C in Headers.Iterate loop
         Append (Response_Head, String_Maps.Key (C) & ": " & String_Maps.Element (C) & CRLF);
      end loop;
      Append (Response_Head, CRLF);
      Send_All (Client, To_String (Response_Head));
      if not No_Content and then Request.Method /= HEAD then
         Send_All (Client, To_String (Response.Content));
      end if;
   exception
      when NAT.Net.Backend.Network_Error | NAT.Net.Backend.Timeout_Error => null; -- client went away
   end Write_Response;

   procedure Read_Request
     (Client  : in out NAT.Net.Connections.Connection_Type;
      Port    : NAT.Web.Port_Type;
      Request : out Request_Type;
      Valid   : out Boolean) is
   begin
      Valid := False;
      Parse_Request (Client, Port, Request);
      Valid := True;
   exception
      when E : HTTP_Error =>
         declare
            Status : constant String := Ada.Exceptions.Exception_Message (E);
            Response : Response_Type;
         begin
            Response.Status := Status_Type'Value (Status (Status'First .. Status'First + 2));
            Response.Content := To_Unbounded_String (Status);
            if Response.Status = 405 then
               Response.Headers.Insert ("allow", "GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS");
            end if;
            Write_Response (Client, Request, Response);
         end;
      when NAT.Net.Backend.Network_Error | NAT.Net.Backend.Timeout_Error | Peer_Closed => null;
   end Read_Request;
end NAT.Web.HTTP;
