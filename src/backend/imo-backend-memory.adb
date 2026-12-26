package body IMO.Backend.Memory is

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Units.Clear;
      Store.Buildings.Clear;
      Store.Properties.Clear;
      -- Keep the ID sequence across application sessions.
   end Reset;

   function Find_Property (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Properties.First_Index .. Store.Properties.Last_Index loop
         if Store.Properties.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Property not found";
   end Find_Property;

   overriding procedure Save_Property
     (Store : in out Memory_Type; Item : in out Property_Record_Type)
   is
      Saved : Property_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Properties.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Properties.Replace_Element (Find_Property (Store, Item.Id), Item);
      end if;
   end Save_Property;

   overriding function Get_Property
     (Store : Memory_Type; Id : Id_Type) return Property_Record_Type is
     (Store.Properties.Element (Find_Property (Store, Id)));

   overriding procedure Delete_Property (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Properties.Delete (Find_Property (Store, Id));
   end Delete_Property;

   overriding function Get_Property_List (Store : Memory_Type) return Property_Vectors.Vector is
     (Store.Properties);

   function Find_Building (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Buildings.First_Index .. Store.Buildings.Last_Index loop
         if Store.Buildings.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Building not found";
   end Find_Building;

   overriding procedure Save_Building
     (Store : in out Memory_Type; Item : in out Building_Record_Type)
   is
      Saved : Building_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Buildings.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Buildings.Replace_Element (Find_Building (Store, Item.Id), Item);
      end if;
   end Save_Building;

   overriding function Get_Building
     (Store : Memory_Type; Id : Id_Type) return Building_Record_Type is
     (Store.Buildings.Element (Find_Building (Store, Id)));

   overriding procedure Delete_Building (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Buildings.Delete (Find_Building (Store, Id));
   end Delete_Building;

   overriding function Get_Building_List (Store : Memory_Type) return Building_Vectors.Vector is
     (Store.Buildings);

   function Find_Unit (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Units.First_Index .. Store.Units.Last_Index loop
         if Store.Units.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Unit not found";
   end Find_Unit;

   overriding procedure Save_Unit
     (Store : in out Memory_Type; Item : in out Unit_Record_Type)
   is
      Saved : Unit_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Units.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Units.Replace_Element (Find_Unit (Store, Item.Id), Item);
      end if;
   end Save_Unit;

   overriding function Get_Unit
     (Store : Memory_Type; Id : Id_Type) return Unit_Record_Type is
     (Store.Units.Element (Find_Unit (Store, Id)));

   overriding procedure Delete_Unit (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Units.Delete (Find_Unit (Store, Id));
   end Delete_Unit;

   overriding function Get_Unit_List
     (Store : Memory_Type) return Unit_Vectors.Vector is
     (Store.Units);
end IMO.Backend.Memory;
