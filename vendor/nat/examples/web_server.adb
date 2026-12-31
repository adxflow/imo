with NAT.Web.Server;
with NAT.Web.Requests;  use NAT.Web.Requests;
with NAT.Web.Responses; use NAT.Web.Responses;

procedure Web_Server is
   procedure Handle_Request
     (Request : Request_Type; Response : in out Response_Type) is
      pragma Unreferenced (Request);
   begin
      Set_Content (Response, "<h1>Hello World!</h1>");
   end Handle_Request;
begin
   NAT.Web.Server.Run
     (Handler => Handle_Request'Access,
      Port    => 8088);
end Web_Server;
