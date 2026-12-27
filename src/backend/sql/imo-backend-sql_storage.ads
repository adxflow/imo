with Ada.Containers.Vectors;
with IMO.Backend.SQL_Drivers; use IMO.Backend.SQL_Drivers;

private generic
   type Record_Type is private;
   with package Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Record_Type, "=" => <>);

   Table_Name : String;
   Columns : String; -- Non-ID columns, in binding/reading order.
   Entity_Name : String;

   with function Get_Id (Item : Record_Type) return Id_Type;
   with procedure Set_Id (Item : in out Record_Type; Id : Id_Type);
   with procedure Bind_Record (DB : in out Connection_Type'Class; Item : Record_Type);
   with function Read_Record (DB : Connection_Type'Class) return Record_Type;

package IMO.Backend.SQL_Storage is
   procedure Save (DB : in out Connection_Type'Class; Item : in out Record_Type);
   function Get (DB : in out Connection_Type'Class; Id : Id_Type) return Record_Type;
   procedure Delete (DB : in out Connection_Type'Class; Id : Id_Type);
   function Get_List (DB : in out Connection_Type'Class) return Vectors.Vector;
end IMO.Backend.SQL_Storage;
