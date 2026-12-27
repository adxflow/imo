with IMO_Identity;

package IMO is
   State_Error : exception;
   Data_Error  : exception;
   Not_Found   : exception;

   subtype Id_Type is IMO_Identity.Id_Type;
   No_Id : constant Id_Type := IMO_Identity.No_Id;

   -- Ordinary clients cannot construct this key. Ada
   -- requires abstract primitives of a public abstract type to be visible.
   type Lifecycle_Key (<>) is limited private;

   type Object_Type is abstract tagged limited private
     with Type_Invariant'Class => Has_Valid_State (Object_Type);

   function Has_Valid_State (Item : Object_Type'Class) return Boolean;
   function Is_Unbound (Item : Object_Type) return Boolean;
   function Is_Current (Item : Object_Type) return Boolean;
   function Is_Saved (Item : Object_Type) return Boolean;

   function Get_Id (Item : Object_Type) return Id_Type
     with Pre'Class => Is_Current (Item) or else
                       raise State_Error with "Object is unbound or stale";

   procedure Open (Item : in out Object_Type; Id : Id_Type)
     with Pre'Class  => Is_Unbound (Item) or else
                       raise State_Error with "Object is already bound",
          Post'Class => Is_Current (Item) and then
            IMO_Identity."=" (Get_Id (Object_Type'Class (Item)), Id);

   procedure Save (Item : in out Object_Type)
     with Pre'Class  => Is_Current (Item) or else
                       raise State_Error with "Object is unbound or stale",
          Post'Class =>
            (IMO_Identity."=" (Get_Id (Object_Type'Class (Item))'Old, No_Id)
             or IMO_Identity."=" (Get_Id (Object_Type'Class (Item))'Old,
                                   Get_Id (Object_Type'Class (Item))))
            and then Is_Saved (Item);

   procedure Delete (Item : in out Object_Type)
     with Pre'Class  => Is_Saved (Item) or else
                       raise State_Error with "Object is not saved in the current session",
          Post'Class => Is_Unbound (Item);

   -- Internal dispatching hooks: callers have no Lifecycle_Key to pass.
   function Stored_Id (Item : Object_Type; Key : Lifecycle_Key) return Id_Type is abstract;
   procedure Do_Open (Item : in out Object_Type; Id : Id_Type; Key : Lifecycle_Key) is abstract;
   procedure Do_Save (Item : in out Object_Type; Key : Lifecycle_Key) is abstract;
   procedure Do_Delete (Item : in out Object_Type; Key : Lifecycle_Key) is abstract;

private
   type Lifecycle_Key is limited null record;

   subtype Session_Type is Natural;
   No_Session : constant Session_Type := 0;

   type Object_Type is abstract tagged limited record
      Session : Session_Type := No_Session;
   end record;

   function Prepare_Bind (Item : Object_Type'Class) return Session_Type;
end IMO;
