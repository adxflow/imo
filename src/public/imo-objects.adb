with IMO.Core;

package body IMO.Objects is
   procedure Require_Bound (Session : Session_Type) is
   begin
      if Session = No_Session then
         raise State_Error with Entity_Name & " is unbound";
      end if;
      Core.Require_Session (Session);
   end Require_Bound;

   procedure Require_Unbound (Session : Session_Type) is
   begin
      if Session /= No_Session then
         raise State_Error with Entity_Name & " is already bound";
      end if;
   end Require_Unbound;

   procedure Open (Session : in out Session_Type; Data : in out Record_Type; Id : Id_Type) is
      Current : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Session);
      Data := Get_Record (Id);
      Session := Current;
   end Open;

   procedure Save (Session : Session_Type; Data : in out Record_Type) is
   begin
      Require_Bound (Session);
      Save_Record (Data);
   end Save;

   procedure Delete (Session : in out Session_Type; Data : in out Record_Type) is
   begin
      Require_Bound (Session);
      if Record_Id (Data) = No_Id then
         raise State_Error with "Only a saved " & Entity_Name & " can be deleted";
      end if;
      Delete_Record (Record_Id (Data));
      Data := Empty_Record;
      Session := No_Session;
   end Delete;

   function Get_Id (Session : Session_Type; Data : Record_Type) return Id_Type is
   begin
      Require_Bound (Session);
      return Record_Id (Data);
   end Get_Id;
end IMO.Objects;
