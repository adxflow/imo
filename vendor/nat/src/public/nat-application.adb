with NAT.Core.Lifetime;
with System; with NAT.Backend;
package body NAT.Application is
   function Is_Alive (Item : Application_Type) return Boolean is (Core.Lifetime.Is_Alive (Item'Address));
   procedure Destroy (Item : in out Application_Type) is
   begin Core.Lifetime.Destroy (Item'Address); end Destroy;
   overriding procedure Finalize (Item : in out Application_Type) is
   begin Destroy (Item); end Finalize;
   procedure Create (Item : in out Application_Type) is
   begin
      Core.Lifetime.Create (Item'Address, System.Null_Address, Backend.Application);
   end Create;
   procedure Run (Item : in out Application_Type) is
   begin Core.Lifetime.Run (Item'Address); end Run;
end NAT.Application;
