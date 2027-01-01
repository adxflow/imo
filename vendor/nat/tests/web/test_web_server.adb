with Ada.Command_Line;
with Ada.Real_Time; use Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with NAT.Web;
with NAT.Web.Requests;  use NAT.Web.Requests;
with NAT.Web.Responses; use NAT.Web.Responses;
with NAT.Web.Server;

procedure Test_Web_Server is
   use type NAT.Web.Method_Type;
   Running : Boolean := True;
   Server : NAT.Web.Server.Server_Type;
   Nested_Count : Natural := 0;
   Load_Count : Natural := 0;
   Total_Count : Natural := 0;
   Idle_Stop : constant Boolean := Ada.Command_Line.Argument_Count = 1
     and then Ada.Command_Line.Argument (1) = "--idle-stop";
   Deadline : constant Time := Clock + Seconds (1);
   function Continue return Boolean is
     (Running and then (not Idle_Stop or else Clock < Deadline));

   function Image (Value : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Both));

   procedure Handle_Request
     (Request : Request_Type; Response : in out Response_Type) is
      Path : constant String := Get_Path (Request);
   begin
      Total_Count := Total_Count + 1;
      if Path = "/hello" then
         Set_Header (Response, "X-NAT-Test", Get_Header (Request, "X-Test"));
         Set_Content (Response, "Hello " & Get_Parameter (Request, "name"),
           "text/plain; charset=utf-8");
      elsif Path = "/echo" then
         if Get_Method (Request) = NAT.Web.POST then Set_Status (Response, 201); end if;
         Set_Header (Response, "X-Method", NAT.Web.Method_Type'Image (Get_Method (Request)));
         Set_Content (Response, Get_Body (Request), "application/json");
      elsif Path = "/form" then
         Set_Content (Response, Get_Parameter (Request, "name") & "|" &
           Get_Parameter (Request, "note"), "text/plain; charset=utf-8");
      elsif Path = "/empty" then
         Set_Status (Response, 204);
         Set_Content (Response, "must not be sent");
      elsif Path = "/metadata" then
         Set_Status (Response, 202);
         Set_Header (Response, "X-NAT-Test", "old");
         Set_Header (Response, "x-nat-test", "replacement");
         Set_Content (Response, "old body", "application/json");
         Set_Content (Response, "Antwort + " & Character'Val (16#C3#) &
           Character'Val (16#84#), "text/plain; charset=utf-8");
      elsif Path = "/redirect" then
         Set_Status (Response, 302);
         Set_Header (Response, "Location", "/hello?name=Ada");
         Set_Content (Response, "");
      elsif Path = "/not-modified" then
         Set_Status (Response, 304);
         Set_Header (Response, "ETag", """nat-test""");
         Set_Content (Response, "must not be sent");
      elsif Path = "/inspect" then
         Set_Content (Response,
           NAT.Web.Method_Type'Image (Get_Method (Request)) & "|" &
           Get_Path (Request) & "|" & Get_Target (Request) & "|" &
           Get_Content_Type (Request) & "|" & Get_Header (Request, "x-test") &
           "|" & Get_Parameter (Request, "name"), "text/plain; charset=utf-8");
      elsif Path = "/large" then
         declare
            Data : String (1 .. 1024 * 1024 + 17);
         begin
            for I in Data'Range loop
               Data (I) := Character'Val ((I - Data'First) mod 256);
            end loop;
            Set_Content (Response, Data, "application/octet-stream");
         end;
      elsif Path = "/binary-echo" then
         Set_Content (Response, Get_Body (Request), "application/octet-stream");
      elsif Path = "/load" then
         Load_Count := Load_Count + 1;
         Set_Header (Response, "X-Request-Id", Get_Parameter (Request, "id"));
         Set_Content (Response, Get_Parameter (Request, "id") & "|" &
           Get_Body (Request), "application/octet-stream");
      elsif Path = "/load-count" then
         Set_Content (Response, Image (Load_Count), "text/plain");
      elsif Path = "/nested" then
         declare
            Reply : Response_Type;
            Finished : Boolean := False;
            function Continue_Nested return Boolean is (not Finished);

            procedure Handle_Nested
              (Inner_Request : Request_Type; Inner_Response : in out Response_Type) is
            begin
               if Get_Path (Inner_Request) = "/nested-finish" then
                  Nested_Count := Nested_Count + 1;
                  Set_Content (Inner_Response, Image (Nested_Count), "text/plain");
                  Finished := True;
               elsif Get_Path (Inner_Request) = "/nested-raise" then
                  raise Program_Error with "Expected nested callback failure";
               else
                  Set_Status (Inner_Response, 404);
               end if;
            end Handle_Nested;
         begin
            Set_Content (Reply, "nested started", "text/plain");
            -- A handler may enter more than one nested loop after replying.
            for I in 1 .. 2 loop
               Finished := False;
               NAT.Web.Server.Run_Nested
                 (Server, Reply, Handle_Nested'Access, Continue_Nested'Access);
               if Get_Path (Request) /= "/nested" then
                  raise Program_Error with "Outer request was overwritten";
               end if;
            end loop;
            Set_Content (Response, "must not be sent again");
         end;
      elsif Path = "/nested-count" then
         Set_Content (Response, Image (Nested_Count), "text/plain");
      elsif Path = "/request-count" then
         Set_Content (Response, Image (Total_Count), "text/plain");
      elsif Path = "/raise" then
         -- This deliberately failing handler exists only in the test binary.
         raise Program_Error with "Expected callback failure";
      elsif Path = "/stop" and then Get_Method (Request) = NAT.Web.POST then
         Set_Content (Response, "stopped");
         Running := False;
      else
         Set_Status (Response, 404);
         Set_Content (Response, "not found");
      end if;
   end Handle_Request;

   procedure Check_Responses is
      Response : Response_Type;
   begin
      begin
         Set_Header (Response, "X-Test", "a" & Character'Val (13) & "bad");
         raise Program_Error with "Accepted header injection";
      exception
         when Constraint_Error => null;
      end;
      begin
         Set_Header (Response, "Content-Length", "1");
         raise Program_Error with "Accepted manual framing header";
      exception
         when Constraint_Error => null;
      end;
      begin
         Set_Header (Response, "tRaNsFeR-EnCoDiNg", "chunked");
         raise Program_Error with "Accepted manual transfer encoding";
      exception
         when Constraint_Error => null;
      end;
      begin
         Set_Header (Response, "X Test", "value");
         raise Program_Error with "Accepted invalid header name";
      exception
         when Constraint_Error => null;
      end;
      begin
         Set_Content (Response, "value", "text/plain" & Character'Val (10) & "bad");
         raise Program_Error with "Accepted content type injection";
      exception
         when Constraint_Error => null;
      end;
      begin
         Set_Status (Response, 100);
         raise Program_Error with "Accepted unsupported informational response";
      exception
         when Constraint_Error => null;
      end;
   end Check_Responses;
begin
   Check_Responses;
   NAT.Web.Server.Run
     (Server, Handler => Handle_Request'Access,
      Continue => Continue'Access,
      Port => 8089);
end Test_Web_Server;
