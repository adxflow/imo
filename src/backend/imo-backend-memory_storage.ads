with Ada.Containers.Vectors;

private generic
   type Record_Type is private;

   with package Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Record_Type,
      "="          => <>);

   with function Get_Id (Item : Record_Type) return Id_Type;
   with procedure Set_Id (Item : in out Record_Type; Id : Id_Type);

   Entity_Name : String;

package IMO.Backend.Memory_Storage is
   procedure Save
     (Items : in out Vectors.Vector;
      Item : in out Record_Type;
      Last_Id : in out Id_Type);

   function Get (Items : Vectors.Vector; Id : Id_Type) return Record_Type;
   procedure Delete (Items : in out Vectors.Vector; Id : Id_Type);
end IMO.Backend.Memory_Storage;
