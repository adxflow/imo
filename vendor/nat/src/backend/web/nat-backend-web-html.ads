with Ada.Streams;
with NAT.Backend.Web.Widgets;

-- Pure rendering of the backend's widget state (no HTTP or IMO dependency).
private package NAT.Backend.Web.HTML is
   function Render
     (State : Widgets.Native_State; Revision : Natural; Notice : String;
      Stop_Requested : Boolean) return String;
   function Encode_Icon (Data : Ada.Streams.Stream_Element_Array) return String;
end NAT.Backend.Web.HTML;
