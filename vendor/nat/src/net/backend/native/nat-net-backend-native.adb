with Ada.Exceptions;
with Ada.Finalization;
with Ada.Real_Time; use Ada.Real_Time;
with Ada.Streams; use Ada.Streams;
with GNAT.Sockets; use GNAT.Sockets;

package body NAT.Net.Backend.Native is

   type Native_Driver is new Driver_Type with null record;

   overriding function Connection_Connect
     (Driver  : in out Native_Driver;
      Host    : String;
      Port    : Port_Type;
      Timeout : Timeout_Type)
      return Connection_Type'Class;

   overriding function Listener_Create
     (Driver : in out Native_Driver;
      Port   : Port_Type;
      Host   : String := "127.0.0.1")
      return Listener_Type'Class;

   -- Stateless driver, selected at build time as in NAT's GUI backend.
   Instance : aliased Native_Driver;

   function Driver return not null access Driver_Type'Class is (Instance'Access);

   -- Native objects own their socket, also when a factory fails partway
   -- through construction or a wrapper is finalized without explicit Close.
   type Socket_Object is abstract new Ada.Finalization.Limited_Controlled
     and Object_Type with record
      Handle : Socket_Type := No_Socket;
   end record;

   overriding procedure Object_Close (Item : in out Socket_Object);
   overriding function Object_Is_Open (Item : Socket_Object) return Boolean;
   overriding procedure Finalize (Item : in out Socket_Object);

   type Native_Connection is new Socket_Object and Connection_Type with record
      Send_Shutdown    : Boolean := False;
      Receive_Shutdown : Boolean := False;
   end record;

   overriding procedure Connection_Send
     (Item    : in out Native_Connection;
      Data    : Data_Type;
      Timeout : Timeout_Type);

   overriding procedure Connection_Receive
     (Item    : in out Native_Connection;
      Data    : out Data_Type;
      Last    : out Stream_Element_Offset;
      Timeout : Timeout_Type);

   overriding procedure Connection_Shutdown
     (Item : in out Native_Connection;
      Mode : Shutdown_Type);

   type Native_Listener is new Socket_Object and Listener_Type with null record;

   overriding function Listener_Accept
     (Item    : in out Native_Listener;
      Timeout : Timeout_Type)
      return Connection_Type'Class;

   overriding function Listener_Get_Port (Item : Native_Listener) return Port_Type;

   procedure Raise_Network (E : Ada.Exceptions.Exception_Occurrence)
     with No_Return;

   procedure Raise_Network (E : Ada.Exceptions.Exception_Occurrence) is
   begin
      case Resolve_Exception (E) is
         when Resource_Temporarily_Unavailable | Connection_Timed_Out =>
            raise Timeout_Error with Ada.Exceptions.Exception_Message (E);
         when others =>
            raise Network_Error with Ada.Exceptions.Exception_Message (E);
      end case;
   end Raise_Network;

   procedure Make_Nonblocking (Socket : Socket_Type) is
      Request : Request_Type := (Non_Blocking_IO, True);
   begin
      Control_Socket (Socket, Request);
   end Make_Nonblocking;

   -- Wait in bounded OS-compatible slices, not by adding an arbitrary
   -- Duration to an absolute deadline (which could overflow).
   function Remaining (Started : Time; Timeout : Timeout_Type)
     return Timeout_Type is
      Elapsed : constant Duration := To_Duration (Clock - Started);
   begin
      if Elapsed >= Timeout then
         return 0.0;
      end if;
      return Timeout - Elapsed;
   end Remaining;

   procedure Check_Budget (Started : Time; Timeout : Timeout_Type) is
   begin
      if Timeout > 0.0 and then Remaining (Started, Timeout) = 0.0 then
         raise Timeout_Error with "Socket operation timed out";
      end if;
   end Check_Budget;

   procedure Wait_Ready
     (Socket : Socket_Type; For_Read : Boolean;
      Started : Time; Timeout : Timeout_Type;
      Connecting : Boolean := False) is
      R, W, E : Socket_Set_Type;
      Status : Selector_Status;
   begin
      loop
         Check_Budget (Started, Timeout);
         Empty (R);
         Empty (W);
         Empty (E);
         if For_Read then
            Set (R, Socket);
         else
            Set (W, Socket);
         end if;
         -- WinSock can report an unsuccessful connect in the exception set.
         if Connecting then
            Set (E, Socket);
         end if;
         Check_Selector (Null_Selector, R, W, E, Status,
                         Timeout => Duration'Min (60.0, Remaining (Started, Timeout)));
         case Status is
            when Completed => return;
            when Aborted => raise Network_Error with "Socket operation aborted";
            when Expired =>
               if Remaining (Started, Timeout) = 0.0 then
                  raise Timeout_Error with "Socket operation timed out";
               end if;
         end case;
      end loop;
   end Wait_Ready;

   -- Nonblocking I/O may briefly report that a socket is not ready even
   -- after a selector notification. Retry within the same caller budget.
   procedure Wait_After_Would_Block
     (Socket : Socket_Type; For_Read : Boolean;
      Started : Time; Timeout : Timeout_Type) is
   begin
      if Timeout = 0.0 then
         raise Timeout_Error with "Socket operation would block";
      end if;
      Wait_Ready (Socket, For_Read, Started, Timeout);
   end Wait_After_Would_Block;

   function Resolve (Host : String) return Inet_Addr_Type is
   begin
      if Host'Length = 0 then
         raise Network_Error with "Empty host";
      end if;
      for C of Host loop
         if C = Character'Val (0) then
            raise Network_Error with "Invalid host";
         end if;
      end loop;
      if Host = "localhost" then
         return Inet_Addr ("127.0.0.1");
      elsif Is_IPv4_Address (Host) then
         return Inet_Addr (Host);
      end if;
      declare
         Host_Info : constant Host_Entry_Type := Get_Host_By_Name (Host);
      begin
         for I in 1 .. Addresses_Length (Host_Info) loop
            declare
               Address : constant Inet_Addr_Type := Addresses (Host_Info, I);
            begin
               if Address.Family = Family_Inet then
                  return Address;
               end if;
            end;
         end loop;
      end;
      raise Network_Error with "No IPv4 address for " & Host;
   exception
      when E : Host_Error | Socket_Error => Raise_Network (E);
   end Resolve;

   procedure Require_Open (Item : Socket_Object'Class) is
   begin
      if Item.Handle = No_Socket then
         raise Network_Error with "Socket is closed";
      end if;
   end Require_Open;

   overriding procedure Object_Close (Item : in out Socket_Object) is
      Handle : constant Socket_Type := Item.Handle;
   begin
      -- Do not retry a failing OS close on a potentially reused descriptor.
      Item.Handle := No_Socket;
      if Handle /= No_Socket then
         Close_Socket (Handle);
      end if;
   exception
      when E : Socket_Error =>
         raise Network_Error with Ada.Exceptions.Exception_Message (E);
   end Object_Close;

   overriding function Object_Is_Open (Item : Socket_Object) return Boolean is
     (Item.Handle /= No_Socket);

   overriding procedure Finalize (Item : in out Socket_Object) is
   begin
      Object_Close (Item);
   exception
      when Network_Error => null; -- Explicit Close reports errors; finalization cannot retry.
   end Finalize;

   overriding function Connection_Connect
     (Driver  : in out Native_Driver;
      Host    : String;
      Port    : Port_Type;
      Timeout : Timeout_Type)
      return Connection_Type'Class is
      pragma Unreferenced (Driver);
   begin
      if Port = 0 then
         raise Network_Error with "Remote port must be nonzero";
      end if;
      declare
         Address : constant Sock_Addr_Type :=
           (Family => Family_Inet, Addr => Resolve (Host),
            Port => GNAT.Sockets.Port_Type (Port));
      begin
         return Result : Native_Connection do
            Create_Socket (Result.Handle);
            Make_Nonblocking (Result.Handle);
            declare
               Started : constant Time := Clock;
            begin
               begin
                  Connect_Socket (Result.Handle, Address);
               exception
                  when E : Socket_Error =>
                     if Resolve_Exception (E) not in Operation_Now_In_Progress |
                       Operation_Already_In_Progress | Resource_Temporarily_Unavailable then
                        raise;
                     end if;
                     Wait_Ready (Result.Handle, False, Started, Timeout, Connecting => True);
                     declare
                        Status : constant Error_Type :=
                          Get_Socket_Option (Result.Handle, Socket_Level, Error).Error;
                     begin
                        if Status = Connection_Timed_Out then
                           raise Timeout_Error with Error_Type'Image (Status);
                        elsif Status /= Success then
                           raise Network_Error with Error_Type'Image (Status);
                        end if;
                     end;
               end;
            end;
         end return;
      end;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Connection_Connect;

   overriding procedure Connection_Send
     (Item    : in out Native_Connection;
      Data    : Data_Type;
      Timeout : Timeout_Type) is
      First : Stream_Element_Offset := Data'First;
      Last : Stream_Element_Offset;
      Started : constant Time := Clock;
   begin
      Require_Open (Item);
      if Data'Length = 0 then return; end if;
      if Item.Send_Shutdown then
         raise Network_Error with "Send direction is shut down";
      end if;
      if Data'First = Stream_Element_Offset'First then
         raise Network_Error with "Buffer cannot represent end of stream";
      end if;

      loop
         Check_Budget (Started, Timeout);
         begin
            Send_Socket (Item.Handle, Data (First .. Data'Last), Last);
            if Last < First then
               raise Network_Error with "Peer closed during send";
            elsif Last = Data'Last then
               return;
            end if;
            First := Last + 1;
         exception
            when E : Socket_Error =>
               if Resolve_Exception (E) = Resource_Temporarily_Unavailable then
                  Wait_After_Would_Block (Item.Handle, False, Started, Timeout);
               else
                  raise;
               end if;
         end;
      end loop;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Connection_Send;

   overriding procedure Connection_Receive
     (Item    : in out Native_Connection;
      Data    : out Data_Type;
      Last    : out Stream_Element_Offset;
      Timeout : Timeout_Type) is
      Started : constant Time := Clock;
   begin
      Require_Open (Item);
      if Data'Length = 0 then
         Last := Data'Last;
         return;
      end if;
      if Data'First = Stream_Element_Offset'First then
         raise Network_Error with "Buffer cannot represent end of stream";
      end if;
      if Item.Receive_Shutdown then
         -- Define EOF consistently, even on systems that retain unread
         -- buffered data after SHUT_RD.
         Last := Data'First - 1;
         return;
      end if;
      loop
         Check_Budget (Started, Timeout);
         begin
            Receive_Socket (Item.Handle, Data, Last);
            return;
         exception
            when E : Socket_Error =>
               if Resolve_Exception (E) = Resource_Temporarily_Unavailable then
                  Wait_After_Would_Block (Item.Handle, True, Started, Timeout);
               else
                  raise;
               end if;
         end;
      end loop;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Connection_Receive;

   overriding procedure Connection_Shutdown
     (Item : in out Native_Connection;
      Mode : Shutdown_Type) is
      Stop_Send : constant Boolean :=
        (Mode in NAT.Net.Backend.Send | NAT.Net.Backend.Both) and then not Item.Send_Shutdown;
      Stop_Receive : constant Boolean :=
        (Mode in NAT.Net.Backend.Receive | NAT.Net.Backend.Both) and then not Item.Receive_Shutdown;
   begin
      Require_Open (Item);
      if Stop_Send and Stop_Receive then
         Shutdown_Socket (Item.Handle, Shut_Read_Write);
      elsif Stop_Send then
         Shutdown_Socket (Item.Handle, Shut_Write);
      elsif Stop_Receive then
         Shutdown_Socket (Item.Handle, Shut_Read);
      else
         return;
      end if;

      -- Publish only a successful native shutdown; no resources are freed.
      Item.Send_Shutdown := Item.Send_Shutdown or Stop_Send;
      Item.Receive_Shutdown := Item.Receive_Shutdown or Stop_Receive;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Connection_Shutdown;

   overriding function Listener_Create
     (Driver : in out Native_Driver;
      Port   : Port_Type;
      Host   : String := "127.0.0.1")
      return Listener_Type'Class is
      pragma Unreferenced (Driver);
      Address : constant Sock_Addr_Type :=
        (Family => Family_Inet, Addr => Resolve (Host),
         Port => GNAT.Sockets.Port_Type (Port));
   begin
      return Result : Native_Listener do
         Create_Socket (Result.Handle);
         Set_Socket_Option (Result.Handle, Socket_Level, (Reuse_Address, True));
         Bind_Socket (Result.Handle, Address);
         Listen_Socket (Result.Handle, 64);
         Make_Nonblocking (Result.Handle);
      end return;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Listener_Create;

   overriding function Listener_Accept
     (Item    : in out Native_Listener;
      Timeout : Timeout_Type)
      return Connection_Type'Class is
      Address : Sock_Addr_Type;
      Started : constant Time := Clock;
   begin
      Require_Open (Item);
      return Result : Native_Connection do
         loop
            Check_Budget (Started, Timeout);
            begin
               Accept_Socket (Item.Handle, Result.Handle, Address);
               exit;
            exception
               when E : Socket_Error =>
                  if Resolve_Exception (E) = Resource_Temporarily_Unavailable then
                     Wait_After_Would_Block (Item.Handle, True, Started, Timeout);
                  else
                     raise;
                  end if;
            end;
         end loop;
         -- Inheritance of nonblocking mode is OS-dependent.
         Make_Nonblocking (Result.Handle);
      end return;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Listener_Accept;

   overriding function Listener_Get_Port (Item : Native_Listener) return Port_Type is
   begin
      Require_Open (Item);
      declare
         Address : constant Sock_Addr_Type := Get_Socket_Name (Item.Handle);
      begin
         if Address.Family /= Family_Inet or else Address.Port = 0 then
            raise Network_Error with "Cannot determine listener port";
         end if;
         return Port_Type (Address.Port);
      end;
   exception
      when E : Socket_Error => Raise_Network (E);
   end Listener_Get_Port;

end NAT.Net.Backend.Native;
