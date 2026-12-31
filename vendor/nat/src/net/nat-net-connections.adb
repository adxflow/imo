with NAT.Net.Backend;
with NAT.Net.Backend.Selected;
with NAT.Net.Objects;

package body NAT.Net.Connections is

   procedure Connect
     (Item    : in out Connection_Type;
      Host    : String;
      Port    : Port_Type;
      Timeout : Timeout_Type := Default_Timeout) is
      Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;

      function Factory return Backend.Object_Type'Class is
        (Driver.Connection_Connect (Host, Port, Timeout));
   begin
      Objects.Bind (Item, Factory'Access);
   end Connect;

   procedure Send
     (Item    : in out Connection_Type;
      Data    : Data_Type;
      Timeout : Timeout_Type := Default_Timeout) is
      Object : constant Objects.Object_Access := Objects.Native (Item);
   begin
      Backend.Connection_Type'Class (Object.all).Connection_Send (Data, Timeout);
   end Send;

   procedure Receive
     (Item    : in out Connection_Type;
      Data    : out Data_Type;
      Last    : out Ada.Streams.Stream_Element_Offset;
      Timeout : Timeout_Type := Default_Timeout) is
      Object : constant Objects.Object_Access := Objects.Native (Item);
   begin
      Backend.Connection_Type'Class (Object.all).Connection_Receive (Data, Last, Timeout);
   end Receive;

   procedure Shutdown
     (Item : in out Connection_Type;
      Mode : Shutdown_Type) is
      Object : constant Objects.Object_Access := Objects.Native (Item);
   begin
      Backend.Connection_Type'Class (Object.all).Connection_Shutdown (Mode);
   end Shutdown;

   procedure Close (Item : in out Connection_Type) is
   begin
      Objects.Close (Item);
   end Close;

   function Is_Open (Item : Connection_Type) return Boolean is
     (Objects.Is_Open (Item));

   overriding procedure Finalize (Item : in out Connection_Type) is
   begin
      Objects.Finalize (Item);
   end Finalize;

end NAT.Net.Connections;
