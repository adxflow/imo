with Ada.Streams; use Ada.Streams;
with Ada.Text_IO; use Ada.Text_IO;
with NAT.Net.Backend;
with NAT.Net.Connections; use NAT.Net.Connections;
with NAT.Net.Listeners; use NAT.Net.Listeners;

procedure Test_Net is
   package Net renames NAT.Net.Backend;
   Server, Other : Listener_Type;
   Client, Peer : Connection_Type;
   Port : Net.Port_Type;
   Last : Stream_Element_Offset;
   Buffer : Net.Data_Type (5 .. 260) := (others => 0);
   Empty : Net.Data_Type (1 .. 0);

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then raise Program_Error with Message; end if;
   end Check;

   procedure Read_Exact (Item : in out Connection_Type; Data : out Net.Data_Type) is
      First : Stream_Element_Offset := Data'First;
      End_Index : Stream_Element_Offset;
   begin
      while First <= Data'Last loop
         Receive (Item, Data (First .. Data'Last), End_Index, Timeout => 5.0);
         Check (End_Index >= First, "Unexpected EOF");
         First := End_Index + 1;
      end loop;
   end Read_Exact;

begin
   Check (not Is_Open (Server) and then not Is_Open (Client), "Initial state");
   Close (Server);
   Close (Client);
   begin
      Send (Client, Buffer, Timeout => 5.0);
      raise Program_Error with "Send on closed connection accepted";
   exception
      when Net.Network_Error => null;
   end;
   begin
      Connect (Client, "127.0.0.1", 0, Timeout => 5.0);
      raise Program_Error with "Remote port zero accepted";
   exception
      when Net.Network_Error => null;
   end;
   Check (not Is_Open (Client), "Failed connection published");
   begin
      Shutdown (Client, Net.Both);
      raise Program_Error with "Shutdown of unbound connection accepted";
   exception
      when Net.Network_Error => null;
   end;

   Create (Server, 0);
   Port := Get_Port (Server);
   Check (Port /= 0 and then Is_Open (Server), "Dynamic listener port");
   begin
      Create (Server, 0);
      raise Program_Error with "Double create accepted";
   exception
      when Net.Network_Error => null;
   end;
   begin
      Create (Other, Port);
      raise Program_Error with "Duplicate listener accepted";
   exception
      when Net.Network_Error => null;
   end;
   Check (not Is_Open (Other), "Failed listener published");

   begin
      Accept_Connection (Server, Peer, Timeout => 0.1);
      raise Program_Error with "Empty accept did not time out";
   exception
      when Net.Timeout_Error => null;
   end;
   Check (not Is_Open (Peer) and then Is_Open (Server), "Accept timeout changed lifetime");

   Connect (Client, "localhost", Port, Timeout => 5.0);
   Accept_Connection (Server, Peer, Timeout => 5.0);
   Check (Is_Open (Client) and then Is_Open (Peer), "Connection not open");
   begin
      Connect (Client, "127.0.0.1", Port, Timeout => 5.0);
      raise Program_Error with "Double connect accepted";
   exception
      when Net.Network_Error => null;
   end;
   begin
      Accept_Connection (Server, Peer, Timeout => 5.0);
      raise Program_Error with "Accept overwrote live connection";
   exception
      when Net.Network_Error => null;
   end;
   begin
      Receive (Peer, Buffer, Last, Timeout => 0.1);
      raise Program_Error with "Empty read did not time out";
   exception
      when Net.Timeout_Error => null;
   end;
   Check (Is_Open (Peer), "Read timeout closed connection");

   -- Empty buffers are no-ops; arbitrary nonempty array bounds are respected.
   Send (Peer, Empty, Timeout => 5.0);
   Receive (Peer, Empty, Last, Timeout => 5.0);
   Check (Last = Empty'Last, "Empty read");
   declare
      Data : Net.Data_Type (5 .. 260);
   begin
      for I in Data'Range loop
         Data (I) := Stream_Element (I - Data'First);
      end loop;
      Send (Client, Data, Timeout => 5.0);
      Read_Exact (Peer, Buffer);
      Check (Buffer = Data, "Client to server binary corruption");
      Send (Peer, Buffer, Timeout => 5.0);
      Read_Exact (Client, Buffer);
      Check (Buffer = Data, "Server to client binary corruption");
   end;

   -- Accepted sockets outlive their listener.
   Close (Server);
   Check (not Is_Open (Server) and then Is_Open (Peer), "Listener owned accepted socket");
   Send (Client, (1 => 42), Timeout => 5.0);
   Receive (Peer, Buffer (5 .. 5), Last, Timeout => 5.0);
   Check (Last = 5 and then Buffer (5) = 42, "Accepted socket stopped working");
   Close (Client);
   Receive (Peer, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "EOF not indicated");
   Close (Peer);
   Close (Peer);
   Check (not Is_Open (Peer), "Close not idempotent");

   -- Reuse the same objects and verify scope-based closing of connections.
   Create (Server, Port);
   declare
      Scoped_Client : Connection_Type;
   begin
      Connect (Scoped_Client, "127.0.0.1", Port, Timeout => 5.0);
      Accept_Connection (Server, Peer, Timeout => 5.0);
   end;
   Receive (Peer, Buffer, Last, Timeout => 5.0);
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
      when Net.Network_Error => null;
   end;
   Check (not Is_Open (Client), "Refused connect left a bound wrapper");
   Create (Server, 0);
   Connect (Client, "127.0.0.1", Get_Port (Server), Timeout => 5.0);
   Accept_Connection (Server, Peer, Timeout => 5.0);
   Close (Client);
   Close (Peer);
   Close (Server);
   Put_Line ("PASS: NAT.Net object lifetime, binary transfer, EOF, timeouts, failure rollback, rebind, scope cleanup");

   -- A TCP half-close must notify the peer via EOF while still accepting
   -- a response in the other direction. Is_Open remains a resource query.
   Create (Server, 0);
   Connect (Client, "127.0.0.1", Get_Port (Server), Timeout => 5.0);
   Accept_Connection (Server, Peer, Timeout => 5.0);
   Client.Send ((1 => 42), Timeout => 5.0);
   Client.Shutdown (Net.Send);
   Client.Shutdown (Net.Send);
   Check (Is_Open (Client) and then Is_Open (Peer), "Send shutdown closed connection");
   Receive (Peer, Buffer (5 .. 5), Last, Timeout => 5.0);
   Check (Last = 5 and then Buffer (5) = 42, "Data lost before half-close");
   Receive (Peer, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "Peer did not see write EOF");
   begin
      Client.Send ((1 => 11), Timeout => 5.0);
      raise Program_Error with "Send allowed after send shutdown";
   exception
      when Net.Network_Error => null;
   end;
   Send (Peer, (1 => 99), Timeout => 5.0);
   Shutdown (Peer, Net.Send);
   Receive (Client, Buffer (5 .. 5), Last, Timeout => 5.0);
   Check (Last = 5 and then Buffer (5) = 99, "Half-closed client could not receive");
   Receive (Client, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "Reply EOF missing");
   Close (Client);
   Close (Peer);
   Check (not Is_Open (Client) and then not Is_Open (Peer), "Close after shutdown failed");

   -- Receive shutdown has deterministic EOF even with arbitrary array bounds,
   -- but it must not prevent outgoing bytes. Extending it to Both shuts
   -- down only the direction that had not already been disabled.
   Connect (Client, "127.0.0.1", Get_Port (Server), Timeout => 5.0);
   Accept_Connection (Server, Peer, Timeout => 5.0);
   Client.Shutdown (Net.Receive);
   Client.Shutdown (Net.Receive);
   Check (Is_Open (Client), "Receive shutdown released socket");
   Receive (Client, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "Local receive shutdown did not report EOF");
   Send (Client, (1 => 23), Timeout => 5.0);
   Receive (Peer, Buffer (5 .. 5), Last, Timeout => 5.0);
   Check (Last = 5 and then Buffer (5) = 23, "Receive shutdown disabled send");
   Client.Shutdown (Net.Both);
   Client.Shutdown (Net.Both);
   Check (Is_Open (Client), "Combined shutdown released socket");
   Receive (Peer, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "Combined shutdown did not notify peer");
   begin
      Send (Client, (1 => 24), Timeout => 5.0);
      raise Program_Error with "Send allowed after combined shutdown";
   exception
      when Net.Network_Error => null;
   end;
   Close (Client);
   Close (Peer);

   -- Exercise a single native full shutdown, then explicit Close/reopen.
   Connect (Client, "127.0.0.1", Get_Port (Server), Timeout => 5.0);
   Accept_Connection (Server, Peer, Timeout => 5.0);
   Client.Shutdown (Net.Both);
   Check (Is_Open (Client), "Both shutdown released socket");
   Receive (Client, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "Both shutdown did not disable receive");
   Receive (Peer, Buffer, Last, Timeout => 5.0);
   Check (Last = Buffer'First - 1, "Both shutdown did not notify peer");
   begin
      Send (Client, (1 => 25), Timeout => 5.0);
      raise Program_Error with "Send allowed after Both shutdown";
   exception
      when Net.Network_Error => null;
   end;
   Close (Client);
   Close (Client);
   Close (Peer);
   Connect (Client, "127.0.0.1", Get_Port (Server), Timeout => 5.0);
   Accept_Connection (Server, Peer, Timeout => 5.0);
   Send (Client, (1 => 26), Timeout => 5.0);
   Receive (Peer, Buffer (5 .. 5), Last, Timeout => 5.0);
   Check (Last = 5 and then Buffer (5) = 26, "Reopen retained shutdown state");
   Close (Client);
   Close (Peer);
   Close (Server);
   -- Zero is non-waiting, including when a peer is idle.
   Create (Other, 0);
   begin
      Accept_Connection (Other, Peer, Timeout => 0.0);
      raise Program_Error with "Zero accept waited or succeeded on empty listener";
   exception
      when Net.Timeout_Error => null;
   end;
   Check (not Peer.Is_Open and then Other.Is_Open, "Zero accept changed lifetime");
   begin
      Connect (Client, "127.0.0.1", Other.Get_Port, Timeout => 0.0);
      Check (Client.Is_Open, "Successful zero connect did not publish object");
   exception
      when Net.Timeout_Error =>
         Check (not Client.Is_Open, "Timed-out zero connect published object");
   end;
   Close (Client);
   Close (Other);

   Create (Server, 0);
   Connect (Client, "127.0.0.1", Server.Get_Port, Timeout => Net.Timeout_Type'Last);
   -- An immediate accept may race with handshake completion on some OSes.
   for Attempt in 1 .. 200 loop
      begin
         Accept_Connection (Server, Peer, Timeout => 0.0);
         exit;
      exception
         when Net.Timeout_Error => delay 0.005;
      end;
   end loop;
   Check (Peer.Is_Open, "Zero accept did not obtain queued connection");
   begin
      Receive (Peer, Buffer, Last, Timeout => 0.0);
      raise Program_Error with "Zero read succeeded on idle connection";
   exception
      when Net.Timeout_Error => null;
   end;
   Check (Peer.Is_Open, "Zero read closed connection");
   Send (Client, (1 => 27), Timeout => 0.0);
   Receive (Peer, Buffer (5 .. 5), Last, Timeout => Net.Timeout_Type'Last);
   Check (Last = 5 and then Buffer (5) = 27, "Zero send or maximum read failed");
   Send (Client, (1 => 29), Timeout => 5.0);
   declare
      Ready : Boolean := False;
   begin
      for Attempt in 1 .. 200 loop
         begin
            Receive (Peer, Buffer (5 .. 5), Last, Timeout => 0.0);
            Ready := True;
            exit;
         exception
            when Net.Timeout_Error => delay 0.005;
         end;
      end loop;
      Check (Ready and then Last = 5 and then Buffer (5) = 29,
             "Zero receive did not obtain ready data");
   end;
   Close (Client);
   Close (Peer);
   Connect (Client, "localhost", Server.Get_Port, Timeout => 86_400.0);
   Accept_Connection (Server, Peer, Timeout => Net.Timeout_Type'Last);
   Send (Client, (1 => 28), Timeout => Net.Timeout_Type'Last);
   Receive (Peer, Buffer (5 .. 5), Last, Timeout => 86_400.0);
   Check (Last = 5 and then Buffer (5) = 28, "Long timeout round trip failed");
   Close (Client);
   Close (Peer);
   Close (Server);
   Put_Line ("PASS: Explicit zero, long and maximum timeout values");
   Put_Line ("PASS: NAT.Net Send/Receive/Both shutdown, half-close, EOF, idempotence, Close and reopen");
end Test_Net;
