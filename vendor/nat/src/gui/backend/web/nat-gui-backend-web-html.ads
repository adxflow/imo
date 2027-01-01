with Ada.Streams;
with NAT.GUI.Backend.Web.Widgets;

-- Pure rendering of the backend's widget state (no HTTP or application dependency).
private package NAT.GUI.Backend.Web.HTML is
   function Render
     (State : Widgets.Native_State; Revision : Natural; Notice : String;
      Stop_Requested : Boolean) return String;
   function Render_Confirmation
     (Revision : Natural; Title, Text : String) return String;
   function Encode_Icon (Data : Ada.Streams.Stream_Element_Array) return String;
end NAT.GUI.Backend.Web.HTML;
