with IMO.Types; use IMO.Types;

package body IMO.Backend.Memory is

   function Find (Store : Memory_Type; Id : Haus_Id_Type) return Positive is
   begin
      for I in Store.Haeuser.First_Index .. Store.Haeuser.Last_Index loop
         if Store.Haeuser.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Haus not found";
   end Find;

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Haeuser.Clear;
      -- Do not reuse identifiers across Memory sessions in this process.
   end Reset;

   overriding procedure Insert_Haus
     (Store : in out Memory_Type; Item : in out Haus_Data_Type)
   is
      Saved : Haus_Data_Type := Item;
   begin
      Saved.Id := Store.Last_Id + 1;
      Store.Haeuser.Append (Saved);
      Store.Last_Id := Saved.Id;
      Item.Id := Saved.Id;
   end Insert_Haus;

   overriding procedure Update_Haus
     (Store : in out Memory_Type; Item : Haus_Data_Type) is
   begin
      Store.Haeuser.Replace_Element (Find (Store, Item.Id), Item);
   end Update_Haus;

   overriding function Get_Haus
     (Store : Memory_Type; Id : Haus_Id_Type) return Haus_Data_Type is
   begin
      return Store.Haeuser.Element (Find (Store, Id));
   end Get_Haus;

   overriding procedure Delete_Haus
     (Store : in out Memory_Type; Id : Haus_Id_Type) is
   begin
      Store.Haeuser.Delete (Find (Store, Id));
   end Delete_Haus;

   overriding function Get_Haeuser
     (Store : Memory_Type) return Haus_Vectors.Vector is
   begin
      return Store.Haeuser;
   end Get_Haeuser;

end IMO.Backend.Memory;
