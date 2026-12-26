package NAT.Core.Session is
   function Accessible return Boolean;
   procedure Claim;
   procedure Check;
   procedure Release;
end NAT.Core.Session;
