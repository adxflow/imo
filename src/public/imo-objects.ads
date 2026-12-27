private generic
   type Record_Type is private;
   Empty_Record : Record_Type;
   Entity_Name : String;
   with function Record_Id (Data : Record_Type) return Id_Type;
   with function Get_Record (Id : Id_Type) return Record_Type;
   with procedure Save_Record (Data : in out Record_Type);
   with procedure Delete_Record (Id : Id_Type);
package IMO.Objects is
   procedure Require_Unbound (Session : Session_Type);
   procedure Open (Session : in out Session_Type; Data : in out Record_Type; Id : Id_Type);
   procedure Save (Session : Session_Type; Data : in out Record_Type);
   procedure Delete (Session : in out Session_Type; Data : in out Record_Type);
   function Get_Id (Session : Session_Type; Data : Record_Type) return Id_Type;
end IMO.Objects;
