package NAT.Backend.Web is
   -- Experimental single-user, loopback-only browser adapter.
   function Driver return not null access Driver_Type'Class;
end NAT.Backend.Web;
