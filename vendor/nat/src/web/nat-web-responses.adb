with Ada.Characters.Handling;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.Web.Protocol;

package body NAT.Web.Responses is
   procedure Set_Status (Item : in out Response_Type; Status : Status_Type) is
   begin
      if Status < 200 then raise Constraint_Error with "Informational HTTP responses are unsupported"; end if;
      Item.Status := Status;
   end Set_Status;

   procedure Set_Header
     (Item : in out Response_Type; Name, Value : String) is
      Key : constant String := Ada.Characters.Handling.To_Lower (Name);
   begin
      if not Protocol.Valid_Header_Name (Name) or else not Protocol.Valid_Header_Value (Value) then
         raise Constraint_Error with "Invalid HTTP response header";
      end if;
      if Key in "content-length" | "transfer-encoding" | "connection" | "content-type" then
         raise Constraint_Error with "HTTP framing header is reserved";
      end if;
      Item.Headers.Include (Key, Value);
   end Set_Header;

   procedure Set_Content
     (Item : in out Response_Type; Content : String;
      Content_Type : String := "text/html; charset=utf-8") is
   begin
      if Content_Type'Length = 0 or else not Protocol.Valid_Header_Value (Content_Type) then
         raise Constraint_Error with "Invalid HTTP content type";
      end if;
      Item.Media_Type := To_Unbounded_String (Content_Type);
      Item.Content := To_Unbounded_String (Content);
   end Set_Content;
end NAT.Web.Responses;
