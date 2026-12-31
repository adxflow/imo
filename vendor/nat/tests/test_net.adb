with Ada.Streams; use Ada.Streams;
with Ada.Text_IO; use Ada.Text_IO;
with NAT.Net; use NAT.Net;
with NAT.Net.Connections; use NAT.Net.Connections;
with NAT.Net.Listeners; use NAT.Net.Listeners;

procedure Test_Net is
   Server, Other : Listener_Type;
   Client, Peer : Connection_Type;
   Port : Port_Type;
   Last : Stream_Element_Offset;
   Buffer : Data_Type (5 .. 260) := (others => 0);
   Empty : Data_Type (1 .. 0);

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Read_Exact (Item : in out Connection_Type; Data : out Data_Type) is
      First : Stream_Element_Offset := Data'First;
      End_Index : Stream_Element_Offset;
   begin
      while First <= Data'Last loop
         Receive (Item, Data (First .. Data'Last), End_Index);
         Check (End_Index >= First, "Unexpected EOF");
         First := End_Index + 1;
      end loop;
   end Read_Exact;

begin
   Check (not Is_Open (Server) and then not Is_Open (Client), "Initial state");
   Close (Server);
   Close (Client);
   begin
      Send (Client, Buffer);
      raise Program_Error with "Send on closed connection accepted";
   exception
      when Network_Error => null;
   end;
   begin
      Connect (Client, "127.0.0.1", 0);
      raise Program_Error with "Remote port zero accepted";
   exception
      when Network_Error => null;
   end;
   Check (not Is_Open (Client), "Failed connection published");
   begin
      Shutdown (Client, NAT.Net.Both);
      raise Program_Error with "Shutdown of unbound connection accepted";
   exception
      when Network_Error => null;
   end;

   Create (Server, 0);
   Port := Get_Port (Server);
   Check (Port /= 0 and then Is_Open (Server), "Dynamic listener port");
   begin
      Create (Server, 0);
      raise Program_Error with "Double create accepted";
   exception
      when Network_Error => null;
   end;
   begin
      Create (Other, Port);
      raise Program_Error with "Duplicate listener accepted";
   exception
      when Network_Error => null;
   end;
   Check (not Is_Open (Other), "Failed listener published");

   begin
      Accept_Connection (Server, Peer, Timeout => 0.1);
      raise Program_Error with "Empty accept did not time out";
   exception
      when Timeout_Error => null;
   end;
   Check (not Is_Open (Peer) and then Is_Open (Server), "Accept timeout changed lifetime");

   Connect (Client, "localhost", Port);
   Accept_Connection (Server, Peer);
   Check (Is_Open (Client) and then Is_Open (Peer), "Connection not open");
   begin
      Connect (Client, "127.0.0.1", Port);
      raise Program_Error with "Double connect accepted";
   exception
      when Network_Error => null;
   end;
   begin
      Accept_Connection (Server, Peer);
      raise Program_Error with "Accept overwrote live connection";
   exception
      when Network_Error => null;
   end;
   begin
      Receive (Peer, Buffer, Last, Timeout => 0.1);
      raise Program_Error with "Empty read did not time out";
   exception
      when Timeout_Error => null;
   end;
   Check (Is_Open (Peer), "Read timeout closed connection");

   -- Empty buffers are no-ops; arbitrary nonempty array bounds are respected.
   Send (Peer, Empty);
   Receive (Peer, Empty, Last);
   Check (Last = Empty'Last, "Empty read");
   declare
      Data : Data_Type (5 .. 260);
   begin
      for I in Data'Range loop
         Data (I) := Stream_Element (I - Data'First);
      end loop;
      Send (Client, Data);
      Read_Exact (Peer, Buffer);
      Check (Buffer = Data, "Client to server binary corruption");
      Send (Peer, Buffer);
      Read_Exact (Client, Buffer);
      Check (Buffer = Data, "Server to client binary corruption");
   end;

   -- Accepted sockets outlive their listener.
   Close (Server);
   Check (not Is_Open (Server) and then Is_Open (Peer), "Listener owned accepted socket");
   Send (Client, (1 => 42));
   Receive (Peer, Buffer (5 .. 5), Last);
   Check (Last = 5 and then Buffer (5) = 42, "Accepted socket stopped working");
   Close (Client);
   Receive (Peer, Buffer, Last);
   Check (Last = Buffer'First - 1, "EOF not indicated");
   Close (Peer);
   Close (Peer);
   Check (not Is_Open (Peer), "Close not idempotent");

   -- Reuse the same objects and verify scope-based closing of connections.
   Create (Server, Port);
   declare
      Scoped_Client : Connection_Type;
   begin
      Connect (Scoped_Client, "127.0.0.1", Port);
      Accept_Connection (Server, Peer);
   end;
   Receive (Peer, Buffer, Last);
   Check (Last = Buffer'First - 1, "Connection finalization did not close socket");
   Close (Peer);
   Close (Server);

   -- A scoped listener must release its bound port.
   declare
      Scoped_Listener : Listener_Type;
   begin
      Create (Scoped_Listener, 0);
      Port := Get_Port (Scoped_Listener);
   end;
   Create (Server, Port);
   Close (Server);
   begin
      Connect (Client, "127.0.0.1", Port, Timeout => 0.5);
      raise Program_Error with "Connected to closed listener";
   exception
      when Network_Error => null;
   end;
   Check (not Is_Open (Client), "Refused connect left a bound wrapper");
   Create (Server, 0);
   Connect (Client, "127.0.0.1", Get_Port (Server));
   Accept_Connection (Server, Peer);
   Close (Client);
   Close (Peer);
   Close (Server);
   Put_Line ("PASS: NAT.Net object lifetime, binary transfer, EOF, timeouts, failure rollback, rebind, scope cleanup");

   -- A TCP half-close must notify the peer via EOF while still accepting
   -- a response in the other direction. Is_Open remains a resource query.
   Create (Server, 0);
   Connect (Client, "127.0.0.1", Get_Port (Server));
   Accept_Connection (Server, Peer);
   Client.Send ((1 => 42));
   Client.Shutdown (Send);
   Client.Shutdown (NAT.Net.Send);
   Check (Is_Open (Client) and then Is_Open (Peer), "Send shutdown closed connection");
   Receive (Peer, Buffer (5 .. 5), Last);
   Check (Last = 5 and then Buffer (5) = 42, "Data lost before half-close");
   Receive (Peer, Buffer, Last);
   Check (Last = Buffer'First - 1, "Peer did not see write EOF");
   begin
      Client.Send ((1 => 11));
      raise Program_Error with "Send allowed after send shutdown";
   exception
      when Network_Error => null;
   end;
   Send (Peer, (1 => 99));
   Shutdown (Peer, NAT.Net.Send);
   Receive (Client, Buffer (5 .. 5), Last);
   Check (Last = 5 and then Buffer (5) = 99, "Half-closed client could not receive");
   Receive (Client, Buffer, Last);
   Check (Last = Buffer'First - 1, "Reply EOF missing");
   Close (Client);
   Close (Peer);
   Check (not Is_Open (Client) and then not Is_Open (Peer), "Close after shutdown failed");

   -- Receive shutdown has deterministic EOF even with arbitrary array bounds,
   -- but it must not prevent outgoing bytes. Extending it to Both shuts
   -- down only the direction that had not already been disabled.
   Connect (Client, "127.0.0.1", Get_Port (Server));
   Accept_Connection (Server, Peer);
   Client.Shutdown (Receive);
   Client.Shutdown (NAT.Net.Receive);
   Check (Is_Open (Client), "Receive shutdown released socket");
   Receive (Client, Buffer, Last);
   Check (Last = Buffer'First - 1, "Local receive shutdown did not report EOF");
   Send (Client, (1 => 23));
   Receive (Peer, Buffer (5 .. 5), Last);
   Check (Last = 5 and then Buffer (5) = 23, "Receive shutdown disabled send");
   Client.Shutdown (Both);
   Client.Shutdown (Both);
   Check (Is_Open (Client), "Combined shutdown released socket");
   Receive (Peer, Buffer, Last);
   Check (Last = Buffer'First - 1, "Combined shutdown did not notify peer");
   begin
      Send (Client, (1 => 24));
      raise Program_Error with "Send allowed after combined shutdown";
   exception
      when Network_Error => null;
   end;
   Close (Client);
   Close (Peer);

   -- Exercise a single native full shutdown, then explicit Close/reopen.
   Connect (Client, "127.0.0.1", Get_Port (Server));
   Accept_Connection (Server, Peer);
   Client.Shutdown (Both);
   Check (Is_Open (Client), "Both shutdown released socket");
   Receive (Client, Buffer, Last);
   Check (Last = Buffer'First - 1, "Both shutdown did not disable receive");
   Receive (Peer, Buffer, Last);
   Check (Last = Buffer'First - 1, "Both shutdown did not notify peer");
   begin
      Send (Client, (1 => 25));
      raise Program_Error with "Send allowed after Both shutdown";
   exception
      when Network_Error => null;
   end;
   Close (Client);
   Close (Client);
   Close (Peer);
   Connect (Client, "127.0.0.1", Get_Port (Server));
   Accept_Connection (Server, Peer);
   Send (Client, (1 => 26));
   Receive (Peer, Buffer (5 .. 5), Last);
   Check (Last = 5 and then Buffer (5) = 26, "Reopen retained shutdown state");
   Close (Client);
   Close (Peer);
   Close (Server);
   Put_Line ("PASS: NAT.Net Send/Receive/Both shutdown, half-close, EOF, idempotence, Close and reopen");
end Test_Net;
