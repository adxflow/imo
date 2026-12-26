with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Backend;

private package IMO.Core is
   procedure Initialize (Store : not null Backend.Backend_Access);
   procedure Shutdown;
   function Is_Initialized return Boolean;
   function Session return Session_Type;
   procedure Require_Session (Id : Session_Type);

private
   function Driver return not null Backend.Backend_Access;
   procedure Validate_Name (Name : Unbounded_String);
end IMO.Core;
