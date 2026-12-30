with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

private package IMO.Core is
   procedure Initialize;
   procedure Initialize (Location : String);
   procedure Shutdown;
   function Is_Initialized return Boolean;
   function Session return Session_Type;
   function Is_Current (Id : Session_Type) return Boolean;
   procedure Require_Session (Id : Session_Type);

private
   procedure Validate_Name (Name : Unbounded_String);
end IMO.Core;
