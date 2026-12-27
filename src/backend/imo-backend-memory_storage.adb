with IMO.Model.Types; use IMO.Model.Types;

package body IMO.Backend.Memory_Storage is
   function Find (Items : Vectors.Vector; Id : Id_Type) return Positive is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Get_Id (Items.Element (I)) = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with Entity_Name & " not found";
   end Find;

   procedure Save
     (Items : in out Vectors.Vector;
      Item : in out Record_Type;
      Last_Id : in out Id_Type)
   is
      Saved : Record_Type := Item;
   begin
      if Get_Id (Item) = No_Id then
         Set_Id (Saved, Last_Id + 1);
         Items.Append (Saved);
         -- Publish the identity only after successful insertion.
         Last_Id := Get_Id (Saved);
         Set_Id (Item, Last_Id);
      else
         Items.Replace_Element (Find (Items, Get_Id (Item)), Item);
      end if;
   end Save;

   function Get (Items : Vectors.Vector; Id : Id_Type) return Record_Type is
     (Items.Element (Find (Items, Id)));

   procedure Delete (Items : in out Vectors.Vector; Id : Id_Type) is
   begin
      Items.Delete (Find (Items, Id));
   end Delete;
end IMO.Backend.Memory_Storage;
