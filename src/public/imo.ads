package IMO is
   State_Error : exception;
   Data_Error  : exception;
   Not_Found   : exception;

   type Id_Type is new Long_Long_Integer range 0 .. Long_Long_Integer'Last;
   No_Id : constant Id_Type := 0;

   type Object_Type is abstract tagged limited private
     with Type_Invariant'Class => Has_Valid_State (Object_Type);

   function Has_Valid_State (Item : Object_Type) return Boolean;
   function Is_Unbound (Item : Object_Type) return Boolean;
   function Is_Current (Item : Object_Type) return Boolean;
   function Is_Saved (Item : Object_Type) return Boolean;

   function Get_Id (Item : Object_Type) return Id_Type
     with Pre'Class => Is_Current (Item) or else
                       raise State_Error with "Object is unbound or stale";

   procedure Open (Item : in out Object_Type; Id : Id_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then Get_Id (Item) = Id;

   procedure Save (Item : in out Object_Type)
     with Pre'Class  => Is_Current (Item) or else
                       raise State_Error with "Object is unbound or stale",
          Post'Class =>
            (Get_Id (Item)'Old = No_Id or Get_Id (Item)'Old = Get_Id (Item))
            and then Is_Saved (Item);

   procedure Delete (Item : in out Object_Type)
     with Pre'Class  => Is_Saved (Item) or else
                       raise State_Error with "Object is not saved in the current session",
          Post'Class => Is_Unbound (Item);

private
   subtype Session_Type is Natural;
   No_Session : constant Session_Type := 0;

   type Object_Type is abstract tagged limited record
      Session : Session_Type := No_Session;
   end record;

   -- Data.Id remains the single source of identity in each concrete object.
   function Stored_Id (Item : Object_Type) return Id_Type is abstract;
   procedure Do_Open (Item : in out Object_Type; Id : Id_Type) is abstract;
   procedure Do_Save (Item : in out Object_Type) is abstract;
   procedure Do_Delete (Item : in out Object_Type) is abstract;

   procedure Require_Unbound (Item : Object_Type'Class);
end IMO;
