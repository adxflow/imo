with NAT.Backend.Web.HTTP;

private package NAT.Backend.Web.Server is

   procedure Run
     (Handler : not null access function
        (Request : HTTP.Request_Type) return String;
      Continue : not null access function return Boolean);

end NAT.Backend.Web.Server;
