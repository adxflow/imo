package IMO is
   type State_Type is (Unbound, New_Object, Existing);

   State_Error : exception;
   Data_Error  : exception;
   Not_Found   : exception;

private
   subtype Session_Type is Natural;
   No_Session : constant Session_Type := 0;
end IMO;
