with IMO.Types; use IMO.Types;
with IMO.Haeuser; use IMO.Haeuser;
with IMO.Wohnungen; use IMO.Wohnungen;

package body IMO.Backend.Memory is

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Wohnungen.Clear;
      Store.Haeuser.Clear;
      -- Keep the ID sequence across application sessions.
   end Reset;

   function Find_Haus (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Haeuser.First_Index .. Store.Haeuser.Last_Index loop
         if Store.Haeuser.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Haus not found";
   end Find_Haus;

   overriding procedure Save_Haus
     (Store : in out Memory_Type; Item : in out Haus_Record_Type)
   is
      Saved : Haus_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Haeuser.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Haeuser.Replace_Element (Find_Haus (Store, Item.Id), Item);
      end if;
   end Save_Haus;

   overriding function Get_Haus
     (Store : Memory_Type; Id : Id_Type) return Haus_Record_Type is
     (Store.Haeuser.Element (Find_Haus (Store, Id)));

   overriding procedure Delete_Haus (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Haeuser.Delete (Find_Haus (Store, Id));
   end Delete_Haus;

   overriding function Get_Haeuser (Store : Memory_Type) return Haus_Vectors.Vector is
     (Store.Haeuser);

   function Find_Wohnung (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Wohnungen.First_Index .. Store.Wohnungen.Last_Index loop
         if Store.Wohnungen.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Wohnung not found";
   end Find_Wohnung;

   overriding procedure Save_Wohnung
     (Store : in out Memory_Type; Item : in out Wohnung_Record_Type)
   is
      Saved : Wohnung_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Wohnungen.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Wohnungen.Replace_Element (Find_Wohnung (Store, Item.Id), Item);
      end if;
   end Save_Wohnung;

   overriding function Get_Wohnung
     (Store : Memory_Type; Id : Id_Type) return Wohnung_Record_Type is
     (Store.Wohnungen.Element (Find_Wohnung (Store, Id)));

   overriding procedure Delete_Wohnung (Store : in out Memory_Type; Id : Id_Type) is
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
