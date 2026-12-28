with IMO.Model.Types; use IMO.Model.Types;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Backend.SQL_Drivers; use IMO.Backend.SQL_Drivers;

private package IMO.Backend.SQL_Values is
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Id_Type);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Integer);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Boolean);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Unbounded_String);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Model.Types.Area_Type);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Model.Types.Amount_Type);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Reading_Type);
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Time_Type);

   function Read_Id (DB : Connection_Type'Class; Column : Natural) return Id_Type;
   function Read_Integer (DB : Connection_Type'Class; Column : Natural) return Integer;
   function Read_Boolean (DB : Connection_Type'Class; Column : Natural) return Boolean;
   function Read_Text (DB : Connection_Type'Class; Column : Natural) return Unbounded_String;
   function Read_Area (DB : Connection_Type'Class; Column : Natural) return Model.Types.Area_Type;
   function Read_Amount (DB : Connection_Type'Class; Column : Natural) return Model.Types.Amount_Type;
   function Read_Reading (DB : Connection_Type'Class; Column : Natural) return Reading_Type;
   function Read_Time (DB : Connection_Type'Class; Column : Natural) return Time_Type;
end IMO.Backend.SQL_Values;
