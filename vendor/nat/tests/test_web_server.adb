with NAT.Web;
with NAT.Web.Requests;  use NAT.Web.Requests;
with NAT.Web.Responses; use NAT.Web.Responses;
with NAT.Web.Server;

procedure Test_Web_Server is
   use type NAT.Web.Method_Type;
   Running : Boolean := True;
   function Continue return Boolean is (Running);

   procedure Handle_Request
     (Request : Request_Type; Response : in out Response_Type) is
      Path : constant String := Get_Path (Request);
   begin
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
   end Check_Responses;
begin
   Check_Responses;
   NAT.Web.Server.Run
     (Handler => Handle_Request'Access,
      Continue => Continue'Access,
      Port => 8089);
end Test_Web_Server;
