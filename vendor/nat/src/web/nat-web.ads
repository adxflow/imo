with Ada.Containers.Indefinite_Ordered_Maps;
with Ada.Strings.Unbounded;

-- Synchronous HTTP for local Ada applications; no dependency on NAT GUI.
package NAT.Web is
   type Method_Type is (GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS);
   type Port_Type is range 1 .. 65_535;
   type Status_Type is range 100 .. 599;
   subtype Text_Type is String;

   Server_Error : exception;

   type Request_Type is private;
   type Response_Type is private;

private
   package String_Maps is new Ada.Containers.Indefinite_Ordered_Maps
     (Key_Type => String, Element_Type => String);
   subtype Text_Value is Ada.Strings.Unbounded.Unbounded_String;

   type Request_Type is record
      Method : Method_Type := GET;
      Target, Path, Media_Type, Content : Text_Value;
      Headers, Query, Form : String_Maps.Map;
   end record;

   type Response_Type is record
      Status : Status_Type := 200;
      Media_Type : Text_Value :=
        Ada.Strings.Unbounded.To_Unbounded_String ("text/html; charset=utf-8");
      Content : Text_Value;
      Headers : String_Maps.Map;
   end record;

   function Valid_Header_Name (Name : String) return Boolean;
   function Valid_Header_Value (Value : String) return Boolean;
   function Value_Of (Data : String_Maps.Map; Name : String) return String;
end NAT.Web;
