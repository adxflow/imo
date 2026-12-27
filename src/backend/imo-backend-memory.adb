with IMO.Backend.Memory_Storage;

package body IMO.Backend.Memory is

   overriding procedure Reset (Store : in out Memory_Type) is
   begin
      Store.Building_Meter_Readings.Clear;
      Store.Unit_Meter_Readings.Clear;
      Store.Building_Meters.Clear;
      Store.Unit_Meters.Clear;
      Store.Metertypes.Clear;
      Store.Units.Clear;
      Store.Invoices.Clear;
      Store.Buildings.Clear;
      Store.Properties.Clear;
      -- Keep the ID sequence across application sessions.
   end Reset;

   overriding procedure Shutdown (Store : in out Memory_Type) is
   begin
      Reset (Store);
   end Shutdown;

   function Get_Id (Item : Property_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Property_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Property_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Property_Record_Type,
      Vectors     => Property_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Property");

   overriding procedure Save_Property
     (Store : in out Memory_Type; Item : in out Property_Record_Type)
   is
   begin
      Property_Storage.Save (Store.Properties, Item, Store.Last_Id);
   end Save_Property;

   overriding function Get_Property
     (Store : Memory_Type; Id : Id_Type) return Property_Record_Type is
     (Property_Storage.Get (Store.Properties, Id));

   overriding procedure Delete_Property (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Property_Storage.Delete (Store.Properties, Id);
   end Delete_Property;

   overriding function Get_Property_List (Store : Memory_Type) return Property_Vectors.Vector is
     (Store.Properties);

   function Get_Id (Item : Building_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Building_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Building_Record_Type,
      Vectors     => Building_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Building");

   overriding procedure Save_Building
     (Store : in out Memory_Type; Item : in out Building_Record_Type)
   is
   begin
      Building_Storage.Save (Store.Buildings, Item, Store.Last_Id);
   end Save_Building;

   overriding function Get_Building
     (Store : Memory_Type; Id : Id_Type) return Building_Record_Type is
     (Building_Storage.Get (Store.Buildings, Id));

   overriding procedure Delete_Building (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Building_Storage.Delete (Store.Buildings, Id);
   end Delete_Building;

   overriding function Get_Building_List (Store : Memory_Type) return Building_Vectors.Vector is
     (Store.Buildings);

   function Get_Id (Item : Unit_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Unit_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Unit_Record_Type,
      Vectors     => Unit_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Unit");

   overriding procedure Save_Unit
     (Store : in out Memory_Type; Item : in out Unit_Record_Type)
   is
   begin
      Unit_Storage.Save (Store.Units, Item, Store.Last_Id);
   end Save_Unit;

   overriding function Get_Unit
     (Store : Memory_Type; Id : Id_Type) return Unit_Record_Type is
     (Unit_Storage.Get (Store.Units, Id));

   overriding procedure Delete_Unit (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Unit_Storage.Delete (Store.Units, Id);
   end Delete_Unit;

   overriding function Get_Unit_List (Store : Memory_Type) return Unit_Vectors.Vector is
     (Store.Units);

   function Get_Id (Item : Metertype_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Metertype_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Metertype_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Metertype_Record_Type,
      Vectors     => Metertype_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Metertype");

   overriding procedure Save_Metertype
     (Store : in out Memory_Type; Item : in out Metertype_Record_Type)
   is
   begin
      Metertype_Storage.Save (Store.Metertypes, Item, Store.Last_Id);
   end Save_Metertype;

   overriding function Get_Metertype
     (Store : Memory_Type; Id : Id_Type) return Metertype_Record_Type is
     (Metertype_Storage.Get (Store.Metertypes, Id));

   overriding procedure Delete_Metertype (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Metertype_Storage.Delete (Store.Metertypes, Id);
   end Delete_Metertype;

   overriding function Get_Metertype_List (Store : Memory_Type) return Metertype_Vectors.Vector is
     (Store.Metertypes);

   function Get_Id (Item : Building_Meter_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Building_Meter_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Building_Meter_Record_Type,
      Vectors     => Building_Meter_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Building_Meter");

   overriding procedure Save_Building_Meter
     (Store : in out Memory_Type; Item : in out Building_Meter_Record_Type)
   is
   begin
      Building_Meter_Storage.Save (Store.Building_Meters, Item, Store.Last_Id);
   end Save_Building_Meter;

   overriding function Get_Building_Meter
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Record_Type is
     (Building_Meter_Storage.Get (Store.Building_Meters, Id));

   overriding procedure Delete_Building_Meter (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Building_Meter_Storage.Delete (Store.Building_Meters, Id);
   end Delete_Building_Meter;

   overriding function Get_Building_Meter_List (Store : Memory_Type) return Building_Meter_Vectors.Vector is
     (Store.Building_Meters);

   function Get_Id (Item : Building_Meter_Reading_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Building_Meter_Reading_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Building_Meter_Reading_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Building_Meter_Reading_Record_Type,
      Vectors     => Building_Meter_Reading_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Building_Meter_Reading");

   overriding procedure Save_Building_Meter_Reading
     (Store : in out Memory_Type; Item : in out Building_Meter_Reading_Record_Type)
   is
   begin
      Building_Meter_Reading_Storage.Save (Store.Building_Meter_Readings, Item, Store.Last_Id);
   end Save_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type is
     (Building_Meter_Reading_Storage.Get (Store.Building_Meter_Readings, Id));

   overriding procedure Delete_Building_Meter_Reading (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Building_Meter_Reading_Storage.Delete (Store.Building_Meter_Readings, Id);
   end Delete_Building_Meter_Reading;

   overriding function Get_Building_Meter_Reading_List (Store : Memory_Type) return Building_Meter_Reading_Vectors.Vector is
     (Store.Building_Meter_Readings);

   function Get_Id (Item : Unit_Meter_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Meter_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Unit_Meter_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Unit_Meter_Record_Type,
      Vectors     => Unit_Meter_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Unit_Meter");

   overriding procedure Save_Unit_Meter
     (Store : in out Memory_Type; Item : in out Unit_Meter_Record_Type)
   is
   begin
      Unit_Meter_Storage.Save (Store.Unit_Meters, Item, Store.Last_Id);
   end Save_Unit_Meter;

   overriding function Get_Unit_Meter
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Record_Type is
     (Unit_Meter_Storage.Get (Store.Unit_Meters, Id));

   overriding procedure Delete_Unit_Meter (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Unit_Meter_Storage.Delete (Store.Unit_Meters, Id);
   end Delete_Unit_Meter;

   overriding function Get_Unit_Meter_List (Store : Memory_Type) return Unit_Meter_Vectors.Vector is
     (Store.Unit_Meters);

   function Get_Id (Item : Unit_Meter_Reading_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Unit_Meter_Reading_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Unit_Meter_Reading_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Unit_Meter_Reading_Record_Type,
      Vectors     => Unit_Meter_Reading_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Unit_Meter_Reading");

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out Memory_Type; Item : in out Unit_Meter_Reading_Record_Type)
   is
   begin
      Unit_Meter_Reading_Storage.Save (Store.Unit_Meter_Readings, Item, Store.Last_Id);
   end Save_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type is
     (Unit_Meter_Reading_Storage.Get (Store.Unit_Meter_Readings, Id));

   overriding procedure Delete_Unit_Meter_Reading (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Unit_Meter_Reading_Storage.Delete (Store.Unit_Meter_Readings, Id);
   end Delete_Unit_Meter_Reading;

   overriding function Get_Unit_Meter_Reading_List (Store : Memory_Type) return Unit_Meter_Reading_Vectors.Vector is
     (Store.Unit_Meter_Readings);

   function Get_Id (Item : Invoice_Record_Type) return Id_Type is (Item.Id);

   procedure Set_Id (Item : in out Invoice_Record_Type; Id : Id_Type) is
   begin
      Item.Id := Id;
   end Set_Id;

   package Invoice_Storage is new IMO.Backend.Memory_Storage
     (Record_Type => Invoice_Record_Type,
      Vectors     => Invoice_Vectors,
      Get_Id      => Get_Id,
      Set_Id      => Set_Id,
      Entity_Name => "Invoice");

   overriding procedure Save_Invoice
     (Store : in out Memory_Type; Item : in out Invoice_Record_Type)
   is
   begin
      Invoice_Storage.Save (Store.Invoices, Item, Store.Last_Id);
   end Save_Invoice;

   overriding function Get_Invoice
     (Store : Memory_Type; Id : Id_Type) return Invoice_Record_Type is
     (Invoice_Storage.Get (Store.Invoices, Id));

   overriding procedure Delete_Invoice (Store : in out Memory_Type; Id : Id_Type) is
   begin
      Invoice_Storage.Delete (Store.Invoices, Id);
   end Delete_Invoice;

   overriding function Get_Invoice_List (Store : Memory_Type) return Invoice_Vectors.Vector is
     (Store.Invoices);
end IMO.Backend.Memory;
