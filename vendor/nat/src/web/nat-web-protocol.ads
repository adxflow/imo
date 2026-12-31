with GNAT.Sockets;

private package NAT.Web.Protocol is
   procedure Serve
     (Client : GNAT.Sockets.Socket_Type; Port : NAT.Web.Port_Type;
      Handler : not null access procedure
        (Request : Request_Type; Response : in out Response_Type));
end NAT.Web.Protocol;
