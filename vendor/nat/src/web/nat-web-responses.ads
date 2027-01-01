package NAT.Web.Responses is
   subtype Response_Type is NAT.Web.Response_Type;

   -- Only final responses (200 .. 599) are supported.
   procedure Set_Status (Item : in out Response_Type; Status : Status_Type);

   -- Header names are case insensitive. Framing and Content-Type are owned
   -- by the protocol and Set_Content, respectively.
   procedure Set_Header
     (Item : in out Response_Type; Name, Value : String);

   procedure Set_Content
     (Item : in out Response_Type; Content : String;
      Content_Type : String := "text/html; charset=utf-8");
end NAT.Web.Responses;
