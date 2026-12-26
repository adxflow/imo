with IMO.Core;
with IMO.Backend.Memory;

package body IMO.Application is
   Memory : aliased Backend.Memory.Memory_Type;

   procedure Initialize is
   begin
      Core.Initialize (Memory'Access);
   end Initialize;

   function Is_Initialized return Boolean is (Core.Is_Initialized);

   procedure Shutdown is
   begin
      Core.Shutdown;
   end Shutdown;
end IMO.Application;
