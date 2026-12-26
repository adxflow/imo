package IMO.Backend.Memory is
   type Memory_Type is new Backend_Type with private;

   overriding procedure Reset (Store : in out Memory_Type);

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

private
   type Memory_Type is new Backend_Type with record
      Properties : Property_Vectors.Vector;
      Buildings  : Building_Vectors.Vector;
      Units      : Unit_Vectors.Vector;
      Last_Id    : Id_Type := No_Id;
   end record;
end IMO.Backend.Memory;
