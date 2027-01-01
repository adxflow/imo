with NAT.Net.Backend;
with NAT.Net.Backend.Selected;
with NAT.Net.Objects;

package body NAT.Net.Listeners is

   procedure Create
     (Item : in out Listener_Type;
      Port : Backend.Port_Type;
      Host : String := "127.0.0.1") is
      Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;

      function Factory return Backend.Object_Type'Class is
        (Driver.Listener_Create (Port, Host));
   begin
      Objects.Bind (Item, Factory'Access);
   end Create;

   procedure Accept_Connection
     (Item       : in out Listener_Type;
      Connection : in out Connections.Connection_Type;
      Timeout    : Backend.Timeout_Type) is
      Object : constant Objects.Object_Access := Objects.Native (Item);

      function Factory return Backend.Object_Type'Class is
        (Backend.Listener_Type'Class (Object.all).Listener_Accept (Timeout));
   begin
      -- Bind checks the destination before consuming a pending connection.
      Objects.Bind (Connection, Factory'Access);
   end Accept_Connection;

   function Get_Port (Item : Listener_Type) return Backend.Port_Type is
      Object : constant Objects.Object_Access := Objects.Native (Item);
   begin
      return Backend.Listener_Type'Class (Object.all).Listener_Get_Port;
   end Get_Port;

   procedure Close (Item : in out Listener_Type) is
   begin
      Objects.Close (Item);
   end Close;

   function Is_Open (Item : Listener_Type) return Boolean is
     (Objects.Is_Open (Item));

   overriding procedure Finalize (Item : in out Listener_Type) is
   begin
      Objects.Finalize (Item);
   end Finalize;

end NAT.Net.Listeners;
