with Ada.Containers.Indefinite_Ordered_Maps;
with Ada.Strings.Unbounded;

-- Single-user, loopback-only transport for NAT's HTML forms.
-- No dependency on widgets, business objects or a foreign HTTP library.
private package NAT.Backend.Web.HTTP is
   type Method_Type is (GET, POST);
   type Request_Type is private;

   function Get_Method (Request : Request_Type) return Method_Type;
   function Get_Path (Request : Request_Type) return String;
   function Form_Value (Request : Request_Type; Name : String) return String;

   procedure Run
     (Page : not null access function (Request : Request_Type) return String;
      Continue : not null access function return Boolean);

private
   package Form_Maps is new Ada.Containers.Indefinite_Ordered_Maps
     (Key_Type => String, Element_Type => String);

   type Request_Type is record
      Method : Method_Type := GET;
      Path : Ada.Strings.Unbounded.Unbounded_String;
      Fields : Form_Maps.Map;
   end record;
end NAT.Backend.Web.HTTP;
