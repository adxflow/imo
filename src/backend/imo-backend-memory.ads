package IMO.Backend.Memory is
   type Memory_Type is new Backend_Type with private;

   overriding procedure Reset (Store : in out Memory_Type);
   overriding procedure Shutdown (Store : in out Memory_Type);

   overriding procedure Save_Property
     (Store : in out Memory_Type; Item : in out Property_Record_Type);
   overriding function Get_Property
     (Store : Memory_Type; Id : Id_Type) return Property_Record_Type;
   overriding procedure Delete_Property (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Property_List (Store : Memory_Type) return Property_Vectors.Vector;

   overriding procedure Save_Building
     (Store : in out Memory_Type; Item : in out Building_Record_Type);
   overriding function Get_Building
     (Store : Memory_Type; Id : Id_Type) return Building_Record_Type;
   overriding procedure Delete_Building (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Building_List (Store : Memory_Type) return Building_Vectors.Vector;

   overriding procedure Save_Unit
     (Store : in out Memory_Type; Item : in out Unit_Record_Type);
   overriding function Get_Unit
     (Store : Memory_Type; Id : Id_Type) return Unit_Record_Type;
   overriding procedure Delete_Unit (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Unit_List
     (Store : Memory_Type) return Unit_Vectors.Vector;

   overriding procedure Save_Metertype
     (Store : in out Memory_Type; Item : in out Metertype_Record_Type);
   overriding function Get_Metertype
     (Store : Memory_Type; Id : Id_Type) return Metertype_Record_Type;
   overriding procedure Delete_Metertype (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Metertype_List
     (Store : Memory_Type) return Metertype_Vectors.Vector;

   overriding procedure Save_Building_Meter
     (Store : in out Memory_Type; Item : in out Building_Meter_Record_Type);
   overriding function Get_Building_Meter
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Record_Type;
   overriding procedure Delete_Building_Meter (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Building_Meter_List
     (Store : Memory_Type) return Building_Meter_Vectors.Vector;

   overriding procedure Save_Building_Meter_Reading
     (Store : in out Memory_Type; Item : in out Building_Meter_Reading_Record_Type);
   overriding function Get_Building_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type;
   overriding procedure Delete_Building_Meter_Reading (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Building_Meter_Reading_List
     (Store : Memory_Type) return Building_Meter_Reading_Vectors.Vector;

   overriding procedure Save_Unit_Meter
     (Store : in out Memory_Type; Item : in out Unit_Meter_Record_Type);
   overriding function Get_Unit_Meter
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Record_Type;
   overriding procedure Delete_Unit_Meter (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Unit_Meter_List
     (Store : Memory_Type) return Unit_Meter_Vectors.Vector;

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out Memory_Type; Item : in out Unit_Meter_Reading_Record_Type);
   overriding function Get_Unit_Meter_Reading
     (Store : Memory_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type;
   overriding procedure Delete_Unit_Meter_Reading (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Unit_Meter_Reading_List
     (Store : Memory_Type) return Unit_Meter_Reading_Vectors.Vector;

   overriding procedure Save_Invoice
     (Store : in out Memory_Type; Item : in out Invoice_Record_Type);
   overriding function Get_Invoice
     (Store : Memory_Type; Id : Id_Type) return Invoice_Record_Type;
   overriding procedure Delete_Invoice (Store : in out Memory_Type; Id : Id_Type);
   overriding function Get_Invoice_List
     (Store : Memory_Type) return Invoice_Vectors.Vector;

private
   type Memory_Type is new Backend_Type with record
      Properties : Property_Vectors.Vector;
      Buildings  : Building_Vectors.Vector;
      Units      : Unit_Vectors.Vector;
      Metertypes : Metertype_Vectors.Vector;
      Building_Meters : Building_Meter_Vectors.Vector;
      Building_Meter_Readings : Building_Meter_Reading_Vectors.Vector;
      Unit_Meters : Unit_Meter_Vectors.Vector;
      Unit_Meter_Readings : Unit_Meter_Reading_Vectors.Vector;
      Invoices : Invoice_Vectors.Vector;
      Last_Id    : Id_Type := No_Id;
   end record;
end IMO.Backend.Memory;
