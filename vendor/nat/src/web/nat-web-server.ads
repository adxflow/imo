with NAT.Web.Requests;
with NAT.Web.Responses;
private with NAT.Net.Connections;
private with NAT.Net.Listeners;

package NAT.Web.Server is
   type Server_Type is limited private;

   -- Loopback only. Calls Handler synchronously on the caller's task.
   -- If Continue is null, the server runs until the process exits.
   procedure Run
     (Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean := null;
      Port : NAT.Web.Port_Type := 8088);

   procedure Run
     (Item : in out Server_Type;
      Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean := null;
      Port : NAT.Web.Port_Type := 8088);

   -- Within a running handler, finish its pending response (if any), then
   -- process requests on the same listener/task until Continue is false.
   -- The outer handler resumes afterward; its response is not sent twice.
   procedure Run_Nested
     (Item : in out Server_Type;
      Reply : Responses.Response_Type;
      Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : not null access function return Boolean);

private
   type Server_Type is limited record
      Listener : NAT.Net.Listeners.Listener_Type;
      Client : NAT.Net.Connections.Connection_Type;
      Port : NAT.Web.Port_Type := 8088;
      Method : Method_Type := GET;
      Running, Handling, Pending : Boolean := False;
   end record;
end NAT.Web.Server;
