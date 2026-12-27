with IMO.Backend.SQL_Drivers;

package IMO.Backend.SQL is
   type SQL_Type is new Backend_Type with private;

   procedure Configure (Store : in out SQL_Type; DB : not null SQL_Drivers.Connection_Access);
   overriding procedure Reset (Store : in out SQL_Type);
   overriding procedure Shutdown (Store : in out SQL_Type);

   overriding procedure Save_Property
     (Store : in out SQL_Type; Item : in out Property_Record_Type);
   overriding function Get_Property
     (Store : SQL_Type; Id : Id_Type) return Property_Record_Type;
   overriding procedure Delete_Property (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Property_List (Store : SQL_Type) return Property_Vectors.Vector;

   overriding procedure Save_Building
     (Store : in out SQL_Type; Item : in out Building_Record_Type);
   overriding function Get_Building
     (Store : SQL_Type; Id : Id_Type) return Building_Record_Type;
   overriding procedure Delete_Building (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Building_List (Store : SQL_Type) return Building_Vectors.Vector;

   overriding procedure Save_Unit
     (Store : in out SQL_Type; Item : in out Unit_Record_Type);
   overriding function Get_Unit
     (Store : SQL_Type; Id : Id_Type) return Unit_Record_Type;
   overriding procedure Delete_Unit (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Unit_List
     (Store : SQL_Type) return Unit_Vectors.Vector;

   overriding procedure Save_Metertype
     (Store : in out SQL_Type; Item : in out Metertype_Record_Type);
   overriding function Get_Metertype
     (Store : SQL_Type; Id : Id_Type) return Metertype_Record_Type;
   overriding procedure Delete_Metertype (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Metertype_List
     (Store : SQL_Type) return Metertype_Vectors.Vector;

   overriding procedure Save_Building_Meter
     (Store : in out SQL_Type; Item : in out Building_Meter_Record_Type);
   overriding function Get_Building_Meter
     (Store : SQL_Type; Id : Id_Type) return Building_Meter_Record_Type;
   overriding procedure Delete_Building_Meter (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Building_Meter_List
     (Store : SQL_Type) return Building_Meter_Vectors.Vector;

   overriding procedure Save_Building_Meter_Reading
     (Store : in out SQL_Type; Item : in out Building_Meter_Reading_Record_Type);
   overriding function Get_Building_Meter_Reading
     (Store : SQL_Type; Id : Id_Type) return Building_Meter_Reading_Record_Type;
   overriding procedure Delete_Building_Meter_Reading (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Building_Meter_Reading_List
     (Store : SQL_Type) return Building_Meter_Reading_Vectors.Vector;

   overriding procedure Save_Unit_Meter
     (Store : in out SQL_Type; Item : in out Unit_Meter_Record_Type);
   overriding function Get_Unit_Meter
     (Store : SQL_Type; Id : Id_Type) return Unit_Meter_Record_Type;
   overriding procedure Delete_Unit_Meter (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Unit_Meter_List
     (Store : SQL_Type) return Unit_Meter_Vectors.Vector;

   overriding procedure Save_Unit_Meter_Reading
     (Store : in out SQL_Type; Item : in out Unit_Meter_Reading_Record_Type);
   overriding function Get_Unit_Meter_Reading
     (Store : SQL_Type; Id : Id_Type) return Unit_Meter_Reading_Record_Type;
   overriding procedure Delete_Unit_Meter_Reading (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Unit_Meter_Reading_List
     (Store : SQL_Type) return Unit_Meter_Reading_Vectors.Vector;

   overriding procedure Save_Invoice
     (Store : in out SQL_Type; Item : in out Invoice_Record_Type);
   overriding function Get_Invoice
     (Store : SQL_Type; Id : Id_Type) return Invoice_Record_Type;
   overriding procedure Delete_Invoice (Store : in out SQL_Type; Id : Id_Type);
   overriding function Get_Invoice_List
     (Store : SQL_Type) return Invoice_Vectors.Vector;

private
   type SQL_Type is new Backend_Type with record
      DB : SQL_Drivers.Connection_Access := null;
   end record;
end IMO.Backend.SQL;
