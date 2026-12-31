with NAT.Web.Requests;
with NAT.Web.Responses;

package NAT.Web.Server is
   -- Loopback only. Calls Handler synchronously on the caller's task.
   -- If Continue is null, the server runs until the process exits.
   procedure Run
     (Handler : not null access procedure
        (Request : Requests.Request_Type;
         Response : in out Responses.Response_Type);
      Continue : access function return Boolean := null;
      Port : NAT.Web.Port_Type := 8088);
end NAT.Web.Server;
