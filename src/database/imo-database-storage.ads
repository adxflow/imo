with Ada.Containers.Vectors;

private generic
   type Record_Type is private;
   with package Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Record_Type, "=" => <>);

   Table_Name : String;
   Columns : String; -- Non-ID columns, in binding/reading order.
   Entity_Name : String;

   with function Get_Id (Item : Record_Type) return Id_Type;
   with procedure Set_Id (Item : in out Record_Type; Id : Id_Type);
   with procedure Bind_Record (DB : in out Statement_Type'Class; Item : Record_Type);
   with function Read_Record (DB : Statement_Type'Class) return Record_Type;
   -- Entity-specific write hook, called only inside Delete_Batch's transaction
   -- after confirming the record is unchanged; must not commit or roll back.
   with procedure Before_Batch_Delete (Id : Id_Type) is null;

package IMO.Database.Storage is
   procedure Save (Item : in out Record_Type);
   function Get (Id : Id_Type) return Record_Type;
   procedure Delete (Id : Id_Type);
   -- Import a complete snapshot of new records in one write transaction.
   -- Existing equal records (ignoring ID) are consumed once per occurrence.
   procedure Insert_Batch (Items : Vectors.Vector; Inserted, Skipped : out Natural);
   -- Delete only the saved records in this exact snapshot, atomically.
   procedure Delete_Batch (Items : Vectors.Vector);
   function Get_List return Vectors.Vector;
end IMO.Database.Storage;
