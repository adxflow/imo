with IMO.Model.Types; use IMO.Model.Types;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

private package IMO.Database.Values is
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Id_Type;
                   Null_If_Unassigned : Boolean := False);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Integer);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Boolean);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Unbounded_String);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Model.Types.Area_Type);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Model.Types.Amount_Type);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Reading_Type);
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Time_Type);

   function Read_Optional_Id (DB : Statement_Type'Class; Column : Positive) return Id_Type;
   function Read_Id (DB : Statement_Type'Class; Column : Positive) return Id_Type;
   function Read_Integer (DB : Statement_Type'Class; Column : Positive) return Integer;
   function Read_Boolean (DB : Statement_Type'Class; Column : Positive) return Boolean;
   function Read_Text (DB : Statement_Type'Class; Column : Positive) return Unbounded_String;
   function Read_Area (DB : Statement_Type'Class; Column : Positive) return Model.Types.Area_Type;
   function Read_Amount (DB : Statement_Type'Class; Column : Positive) return Model.Types.Amount_Type;
   function Read_Reading (DB : Statement_Type'Class; Column : Positive) return Reading_Type;
   function Read_Time (DB : Statement_Type'Class; Column : Positive) return Time_Type;
end IMO.Database.Values;
