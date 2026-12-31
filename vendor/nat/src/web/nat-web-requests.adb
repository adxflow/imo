with Ada.Characters.Handling;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with NAT.Web.Protocol;

package body NAT.Web.Requests is
   function Get_Method (Item : Request_Type) return Method_Type is (Item.Method);
   function Get_Path (Item : Request_Type) return String is (To_String (Item.Path));
   function Get_Target (Item : Request_Type) return String is (To_String (Item.Target));

   function Get_Header (Item : Request_Type; Name : String) return String is
     (Protocol.Value_Of (Item.Headers, Ada.Characters.Handling.To_Lower (Name)));

   function Get_Content_Type (Item : Request_Type) return String is
     (To_String (Item.Media_Type));

   function Get_Parameter (Item : Request_Type; Name : String) return String is
   begin
      if Item.Form.Contains (Name) then return Item.Form.Element (Name); end if;
      return Protocol.Value_Of (Item.Query, Name);
   end Get_Parameter;

   function Get_Body (Item : Request_Type) return String is (To_String (Item.Content));
end NAT.Web.Requests;
