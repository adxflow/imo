with NATDB.Backend;

package body IMO.Database.Values is
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Id_Type) is
   begin
      DB.Set (Index, Long_Long_Integer (Value));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Integer) is
   begin
      DB.Set (Index, Long_Long_Integer (Value));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Boolean) is
   begin
      DB.Set (Index, Long_Long_Integer (Boolean'Pos (Value)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Unbounded_String) is
   begin
      DB.Set (Index, To_String (Value));
   end Bind;

   -- Fixed-point values use scaled integers, never binary floating point.
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Model.Types.Area_Type) is
   begin
      DB.Set (Index, Long_Long_Integer (Value / Model.Types.Area_Type'(0.01)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Model.Types.Amount_Type) is
   begin
      DB.Set (Index, Long_Long_Integer (Value / Model.Types.Amount_Type'(0.01)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Reading_Type) is
   begin
      DB.Set (Index, Long_Long_Integer (Value / Reading_Type'(0.0001)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Time_Type) is
   begin
      DB.Set (Index, NATDB.Backend.Time_Type (Value));
   end Bind;

   function Read_Id (DB : Statement_Type'Class; Column : Positive) return Id_Type is
     (Id_Type (Long_Long_Integer'(DB.Get (Column))));

   function Read_Integer (DB : Statement_Type'Class; Column : Positive) return Integer is
     (Integer (Long_Long_Integer'(DB.Get (Column))));

   function Read_Boolean (DB : Statement_Type'Class; Column : Positive) return Boolean is
   begin
      case Long_Long_Integer'(DB.Get (Column)) is
         when 0 => return False;
         when 1 => return True;
         when others => raise Data_Error with "Invalid Boolean value in SQL record";
      end case;
   end Read_Boolean;

   function Read_Text (DB : Statement_Type'Class; Column : Positive) return Unbounded_String is
     (To_Unbounded_String (String'(DB.Get (Column))));

   function Read_Area (DB : Statement_Type'Class; Column : Positive) return Model.Types.Area_Type is
      Value : constant Long_Long_Integer := Long_Long_Integer'(DB.Get (Column));
   begin
      -- Split before converting, so a scaled value cannot overflow the
      -- intermediate fixed-point subtype.
      return Model.Types.Area_Type (Value / 100) +
        Model.Types.Area_Type (Value rem 100) / 100;
   end Read_Area;

   function Read_Amount (DB : Statement_Type'Class; Column : Positive) return Model.Types.Amount_Type is
      Value : constant Long_Long_Integer := Long_Long_Integer'(DB.Get (Column));
   begin
      -- Split before converting, so a scaled value cannot overflow the
      -- intermediate fixed-point subtype.
      return Model.Types.Amount_Type (Value / 100) +
        Model.Types.Amount_Type (Value rem 100) / 100;
   end Read_Amount;

   function Read_Reading (DB : Statement_Type'Class; Column : Positive) return Reading_Type is
      Value : constant Long_Long_Integer := Long_Long_Integer'(DB.Get (Column));
   begin
      return Reading_Type (Value / 10_000) + Reading_Type (Value rem 10_000) / 10_000;
   end Read_Reading;

   function Read_Time (DB : Statement_Type'Class; Column : Positive) return Time_Type is
     (Time_Type (NATDB.Backend.Time_Type'(DB.Get (Column))));
end IMO.Database.Values;
