with IMO.Types; use IMO.Types;

package body IMO.Backend.Memory is

   function Find_Haus (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Haeuser.First_Index .. Store.Haeuser.Last_Index loop
         if Store.Haeuser.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Haus not found";
   end Find_Haus;

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Wohnungen.Clear;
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
      Store.Haeuser.Replace_Element (Find_Haus (Store, Item.Id), Item);
   end Update_Haus;

   overriding function Get_Haus
     (Store : Memory_Type; Id : Id_Type) return Haus_Data_Type is
   begin
      return Store.Haeuser.Element (Find_Haus (Store, Id));
   end Get_Haus;

   overriding procedure Delete_Haus
     (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Haeuser.Delete (Find_Haus (Store, Id));
   end Delete_Haus;

   overriding function Get_Haeuser
     (Store : Memory_Type) return Haus_Vectors.Vector is
   begin
      return Store.Haeuser;
   end Get_Haeuser;

   function Find_Wohnung (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Wohnungen.First_Index .. Store.Wohnungen.Last_Index loop
         if Store.Wohnungen.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Wohnung not found";
   end Find_Wohnung;

   overriding procedure Insert_Wohnung
     (Store : in out Memory_Type; Item : in out Wohnung_Data_Type)
   is
      Saved : Wohnung_Data_Type := Item;
   begin
      Saved.Id := Store.Last_Id + 1;
      Store.Wohnungen.Append (Saved);
      Store.Last_Id := Saved.Id;
      Item.Id := Saved.Id;
   end Insert_Wohnung;

   overriding procedure Update_Wohnung
     (Store : in out Memory_Type; Item : Wohnung_Data_Type) is
   begin
      Store.Wohnungen.Replace_Element (Find_Wohnung (Store, Item.Id), Item);
   end Update_Wohnung;

   overriding function Get_Wohnung
     (Store : Memory_Type; Id : Id_Type) return Wohnung_Data_Type is
   begin
      return Store.Wohnungen.Element (Find_Wohnung (Store, Id));
   end Get_Wohnung;

   overriding procedure Delete_Wohnung
     (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Wohnungen.Delete (Find_Wohnung (Store, Id));
   end Delete_Wohnung;

   overriding function Get_Wohnungen
     (Store : Memory_Type; Haus_Id : Id_Type) return Wohnung_Vectors.Vector
   is
      Result : Wohnung_Vectors.Vector;
   begin
      if Haus_Id = No_Id then
         return Store.Wohnungen;
      end if;
      for Item of Store.Wohnungen loop
         if Item.Haus_Id = Haus_Id then
            Result.Append (Item);
         end if;
      end loop;
      return Result;
   end Get_Wohnungen;

end IMO.Backend.Memory;
