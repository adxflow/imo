with Ada.Finalization;
package NAT.Application is
   type Application_Type is new Ada.Finalization.Limited_Controlled with private;
   function Is_Alive (Item : Application_Type) return Boolean;
   procedure Destroy (Item : in out Application_Type) with Post => not Is_Alive (Item);
   procedure Create (Item : in out Application_Type) with Post => Item.Is_Alive;
   procedure Run (Item : in out Application_Type);
private
   type Application_Type is new Ada.Finalization.Limited_Controlled with null record;
   overriding procedure Finalize (Item : in out Application_Type);
end NAT.Application;
