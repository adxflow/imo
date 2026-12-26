package body IMO.Backend.Memory is

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Building_Meter_Readings.Clear;
      Store.Unit_Meter_Readings.Clear;
      Store.Building_Meters.Clear;
      Store.Unit_Meters.Clear;
      Store.Metertypes.Clear;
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

   function Find_Metertype (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Metertypes.First_Index .. Store.Metertypes.Last_Index loop
         if Store.Metertypes.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Metertype not found";
   end Find_Metertype;

   overriding procedure Save_Metertype
     (Store : in out Memory_Type; Item : in out Metertype_Record_Type)
   is
      Saved : Metertype_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Metertypes.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Metertypes.Replace_Element (Find_Metertype (Store, Item.Id), Item);
      end if;
   end Save_Metertype;

   overriding function Get_Metertype
     (Store : Memory_Type; Id : Id_Type) return Metertype_Record_Type is
     (Store.Metertypes.Element (Find_Metertype (Store, Id)));

   overriding procedure Delete_Metertype (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Metertypes.Delete (Find_Metertype (Store, Id));
   end Delete_Metertype;

   overriding function Get_Metertype_List
     (Store : Memory_Type) return Metertype_Vectors.Vector is
     (Store.Metertypes);

   function Find_Building_Meter (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Building_Meters.First_Index .. Store.Building_Meters.Last_Index loop
         if Store.Building_Meters.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Building_Meter not found";
   end Find_Building_Meter;

   overriding procedure Save_Building_Meter
     (Store : in out Memory_Type; Item : in out Building_Meter_Record_Type)
   is
      Saved : Building_Meter_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Building_Meters.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Building_Meters.Replace_Element (Find_Building_Meter (Store, Item.Id), Item);
      end if;
   end Save_Building_Meter;

   overriding function Get_Building_Meter
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Record_Type is
     (Store.Building_Meters.Element (Find_Building_Meter (Store, Id)));

   overriding procedure Delete_Building_Meter (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Building_Meters.Delete (Find_Building_Meter (Store, Id));
   end Delete_Building_Meter;

   overriding function Get_Building_Meter_List
     (Store : Memory_Type) return Building_Meter_Vectors.Vector is
     (Store.Building_Meters);

   function Find_Building_Meter_Reading (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Building_Meter_Readings.First_Index .. Store.Building_Meter_Readings.Last_Index loop
         if Store.Building_Meter_Readings.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Building_Meter_Reading not found";
   end Find_Building_Meter_Reading;

   overriding procedure Save_Building_Meter_Reading
     (Store : in out Memory_Type; Item : in out Building_Meter_Reading_Record_Type)
   is
      Saved : Building_Meter_Reading_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Building_Meter_Readings.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Building_Meter_Readings.Replace_Element (Find_Building_Meter_Reading (Store, Item.Id), Item);
      end if;
   end Save_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type is
     (Store.Building_Meter_Readings.Element (Find_Building_Meter_Reading (Store, Id)));

   overriding procedure Delete_Building_Meter_Reading (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Building_Meter_Readings.Delete (Find_Building_Meter_Reading (Store, Id));
   end Delete_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading_List
     (Store : Memory_Type) return Building_Meter_Reading_Vectors.Vector is
     (Store.Building_Meter_Readings);

   function Find_Unit_Meter (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Unit_Meters.First_Index .. Store.Unit_Meters.Last_Index loop
         if Store.Unit_Meters.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Unit_Meter not found";
   end Find_Unit_Meter;

   overriding procedure Save_Unit_Meter
     (Store : in out Memory_Type; Item : in out Unit_Meter_Record_Type)
   is
      Saved : Unit_Meter_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Unit_Meters.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Unit_Meters.Replace_Element (Find_Unit_Meter (Store, Item.Id), Item);
      end if;
   end Save_Unit_Meter;

   overriding function Get_Unit_Meter
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Record_Type is
     (Store.Unit_Meters.Element (Find_Unit_Meter (Store, Id)));

   overriding procedure Delete_Unit_Meter (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Unit_Meters.Delete (Find_Unit_Meter (Store, Id));
   end Delete_Unit_Meter;

   overriding function Get_Unit_Meter_List
     (Store : Memory_Type) return Unit_Meter_Vectors.Vector is
     (Store.Unit_Meters);

   function Find_Unit_Meter_Reading (Store : Memory_Type; Id : Id_Type) return Positive is
   begin
      for I in Store.Unit_Meter_Readings.First_Index .. Store.Unit_Meter_Readings.Last_Index loop
         if Store.Unit_Meter_Readings.Element (I).Id = Id then
            return I;
         end if;
      end loop;
      raise Not_Found with "Unit_Meter_Reading not found";
   end Find_Unit_Meter_Reading;

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out Memory_Type; Item : in out Unit_Meter_Reading_Record_Type)
   is
      Saved : Unit_Meter_Reading_Record_Type := Item;
   begin
      if Item.Id = No_Id then
         Saved.Id := Store.Last_Id + 1;
         Store.Unit_Meter_Readings.Append (Saved);
         Store.Last_Id := Saved.Id;
         Item.Id := Saved.Id;
      else
         Store.Unit_Meter_Readings.Replace_Element (Find_Unit_Meter_Reading (Store, Item.Id), Item);
      end if;
   end Save_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type is
     (Store.Unit_Meter_Readings.Element (Find_Unit_Meter_Reading (Store, Id)));

   overriding procedure Delete_Unit_Meter_Reading (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Store.Unit_Meter_Readings.Delete (Find_Unit_Meter_Reading (Store, Id));
   end Delete_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading_List
     (Store : Memory_Type) return Unit_Meter_Reading_Vectors.Vector is
     (Store.Unit_Meter_Readings);
end IMO.Backend.Memory;
