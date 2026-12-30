with IMO.Core;

package body IMO.Application is
   procedure Initialize is
   begin
      Core.Initialize;
   end Initialize;

   function Is_Initialized return Boolean is (Core.Is_Initialized);

   procedure Shutdown is
   begin
      Core.Shutdown;
   end Shutdown;
end IMO.Application;
