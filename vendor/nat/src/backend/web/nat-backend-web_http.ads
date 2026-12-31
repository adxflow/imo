with EWS.HTTP;

-- Local HTTP transport. Requests are handled synchronously on the caller's
-- task, not by EWS.Server.Serve's background task.
package NAT.Backend.Web_HTTP is
   function Form_Value (Request : EWS.HTTP.Request; Name : String) return String;

   procedure Run
     (Page : not null access function (Request : EWS.HTTP.Request_P) return String;
      Continue : not null access function return Boolean);
end NAT.Backend.Web_HTTP;
