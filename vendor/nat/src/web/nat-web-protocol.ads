with NAT.Net.Connections;

private package NAT.Web.Protocol is

   function Valid_Header_Name (Name : String) return Boolean;
   function Valid_Header_Value (Value : String) return Boolean;
   function Value_Of (Data : String_Maps.Map; Name : String) return String;

   -- Invalid requests receive an HTTP error where possible; a disconnected
   -- client receives nothing. Neither case is dispatched to the handler.
   procedure Read_Request
     (Client  : in out NAT.Net.Connections.Connection_Type;
      Port    : NAT.Web.Port_Type;
      Request : out Request_Type;
      Valid   : out Boolean);

   procedure Write_Response
     (Client   : in out NAT.Net.Connections.Connection_Type;
      Request  : Request_Type;
      Response : Response_Type);

end NAT.Web.Protocol;
