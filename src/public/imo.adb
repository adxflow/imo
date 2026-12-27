with IMO.Core;

package body IMO is
   use type IMO_Identity.Id_Type;

   Key : constant Lifecycle_Key := (null record);

   function Has_Valid_State (Item : Object_Type'Class) return Boolean is
     (Item.Session /= No_Session
      or else Stored_Id (Item, Key) = No_Id);

   function Is_Unbound (Item : Object_Type) return Boolean is
     (Item.Session = No_Session);

   function Is_Current (Item : Object_Type) return Boolean is
     (Core.Is_Current (Item.Session));

   function Is_Saved (Item : Object_Type) return Boolean is
     (Is_Current (Item) and then Stored_Id (Object_Type'Class (Item), Key) /= No_Id);

   function Prepare_Bind (Item : Object_Type'Class) return Session_Type is
   begin
      if Item.Session /= No_Session then
         raise State_Error with "Object is already bound";
      end if;
      return Core.Session;
   end Prepare_Bind;

   procedure Require_Bound (Item : Object_Type'Class) is
   begin
      if Item.Session = No_Session then
         raise State_Error with "Object is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   function Get_Id (Item : Object_Type) return Id_Type is
   begin
      Require_Bound (Item);
      return Stored_Id (Object_Type'Class (Item), Key);
   end Get_Id;

   procedure Open (Item : in out Object_Type; Id : Id_Type) is
      Current : constant Session_Type := Prepare_Bind (Item);
   begin
      -- Bind before dispatch so the class-wide invariant holds at the
      -- hook boundary. Do_Open assigns a complete record only on success.
      Item.Session := Current;
      begin
         Do_Open (Object_Type'Class (Item), Id, Key);
      exception
         when others =>
            Item.Session := No_Session;
            raise;
      end;
   end Open;

   procedure Save (Item : in out Object_Type) is
   begin
      Require_Bound (Item);
      Do_Save (Object_Type'Class (Item), Key);
   end Save;

   procedure Delete (Item : in out Object_Type) is
   begin
      Require_Bound (Item);
      if Stored_Id (Object_Type'Class (Item), Key) = No_Id then
         raise State_Error with "Only a saved object can be deleted";
      end if;
      Do_Delete (Object_Type'Class (Item), Key);
      Item.Session := No_Session;
   end Delete;

end IMO;
