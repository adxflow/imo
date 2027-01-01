package NAT.Web.Requests is
   subtype Request_Type is NAT.Web.Request_Type;

   function Get_Method (Item : Request_Type) return Method_Type;
   -- Path excludes the query; Target retains the original origin-form URL.
   function Get_Path (Item : Request_Type) return String;
   function Get_Target (Item : Request_Type) return String;
   function Get_Header (Item : Request_Type; Name : String) return String;
   function Get_Content_Type (Item : Request_Type) return String;
   -- URL-encoded form parameters take precedence over query parameters.
   -- A missing parameter/header returns the empty string.
   function Get_Parameter (Item : Request_Type; Name : String) return String;
   function Get_Body (Item : Request_Type) return String;
end NAT.Web.Requests;
