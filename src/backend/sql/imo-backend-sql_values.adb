with Ada.Calendar;
with Ada.Calendar.Formatting;
with Ada.Strings;
with Ada.Strings.Fixed;

package body IMO.Backend.SQL_Values is
   package F renames Ada.Calendar.Formatting;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Id_Type) is
   begin
      DB.Bind_Integer (Index, Long_Long_Integer (Value));
   end Bind;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Integer) is
   begin
      DB.Bind_Integer (Index, Long_Long_Integer (Value));
   end Bind;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Boolean) is
   begin
      DB.Bind_Integer (Index, Boolean'Pos (Value));
   end Bind;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Unbounded_String) is
   begin
      DB.Bind_Text (Index, To_String (Value));
   end Bind;

   -- Fixed-point values use scaled integers, never binary floating point.
   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Model.Types.Area_Type) is
   begin
      DB.Bind_Integer (Index, Long_Long_Integer (Value / Model.Types.Area_Type'(0.01)));
   end Bind;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Model.Types.Amount_Type) is
   begin
      DB.Bind_Integer (Index, Long_Long_Integer (Value / Model.Types.Amount_Type'(0.01)));
   end Bind;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Reading_Type) is
   begin
      DB.Bind_Integer (Index, Long_Long_Integer (Value / Reading_Type'(0.0001)));
   end Bind;

   function Fraction_Image (Value : F.Second_Duration) return String is
      Image : constant String := Ada.Strings.Fixed.Trim
        (F.Second_Duration'Image (Value), Ada.Strings.Both);
      Last : Natural := Image'Last;
   begin
      -- Canonical across runtimes with different Duration precision.
      while Last > Image'First + 2 and then Image (Last) = '0' loop
         Last := Last - 1;
      end loop;
      return Image (Image'First .. Last);
   end Fraction_Image;

   procedure Bind (DB : in out Connection_Type'Class; Index : Positive; Value : Time_Type) is
      Y : Ada.Calendar.Year_Number;
      M : Ada.Calendar.Month_Number;
      D : Ada.Calendar.Day_Number;
      H : F.Hour_Number;
      Min : F.Minute_Number;
      S : F.Second_Number;
      Fraction : F.Second_Duration;
      Leap : Boolean;
   begin
      F.Split (Ada.Calendar.Time (Value), Y, M, D, H, Min, S, Fraction, Leap, Time_Zone => 0);
      -- Formatting.Image with its fraction enabled has limited precision.
      -- Use an exact fixed-point fraction and an explicit leap-second flag.
      DB.Bind_Text (Index,
                    F.Image (F.Time_Of (Y, M, D, H, Min, S, Time_Zone => 0),
                             Time_Zone => 0) & "|" &
                    Fraction_Image (Fraction) &
                    (if Leap then "|1" else "|0"));
   end Bind;

   function Read_Id (DB : Connection_Type'Class; Column : Natural) return Id_Type is
     (Id_Type (DB.Get_Integer (Column)));

   function Read_Integer (DB : Connection_Type'Class; Column : Natural) return Integer is
     (Integer (DB.Get_Integer (Column)));

   function Read_Boolean (DB : Connection_Type'Class; Column : Natural) return Boolean is
   begin
      case DB.Get_Integer (Column) is
         when 0 => return False;
         when 1 => return True;
         when others => raise Data_Error with "Invalid Boolean value in SQL record";
      end case;
   end Read_Boolean;

   function Read_Text (DB : Connection_Type'Class; Column : Natural) return Unbounded_String is
     (To_Unbounded_String (DB.Get_Text (Column)));

   function Read_Area (DB : Connection_Type'Class; Column : Natural) return Model.Types.Area_Type is
      Value : constant Long_Long_Integer := DB.Get_Integer (Column);
   begin
      -- Split before converting, so a scaled value cannot overflow the
      -- intermediate fixed-point subtype.
      return Model.Types.Area_Type (Value / 100) +
        Model.Types.Area_Type (Value rem 100) / 100;
   end Read_Area;

   function Read_Amount (DB : Connection_Type'Class; Column : Natural) return Model.Types.Amount_Type is
      Value : constant Long_Long_Integer := DB.Get_Integer (Column);
   begin
      -- Split before converting, so a scaled value cannot overflow the
      -- intermediate fixed-point subtype.
      return Model.Types.Amount_Type (Value / 100) +
        Model.Types.Amount_Type (Value rem 100) / 100;
   end Read_Amount;

   function Read_Reading (DB : Connection_Type'Class; Column : Natural) return Reading_Type is
      Value : constant Long_Long_Integer := DB.Get_Integer (Column);
   begin
      return Reading_Type (Value / 10_000) + Reading_Type (Value rem 10_000) / 10_000;
   end Read_Reading;

   function Read_Time (DB : Connection_Type'Class; Column : Natural) return Time_Type is
      Value : constant String := DB.Get_Text (Column);
      I : constant Positive := Value'First;
   begin
      if Value'Length < 24 or else Value (I + 19) /= '|' or else
        Value (Value'Last - 1) /= '|' or else Value (Value'Last) not in '0' | '1'
      then
         raise Data_Error with "Invalid stored IMO time";
      end if;
      return Time_Type
        (F.Time_Of
           (Year => Ada.Calendar.Year_Number'Value (Value (I .. I + 3)),
            Month => Ada.Calendar.Month_Number'Value (Value (I + 5 .. I + 6)),
            Day => Ada.Calendar.Day_Number'Value (Value (I + 8 .. I + 9)),
            Hour => F.Hour_Number'Value (Value (I + 11 .. I + 12)),
            Minute => F.Minute_Number'Value (Value (I + 14 .. I + 15)),
            Second => F.Second_Number'Value (Value (I + 17 .. I + 18)),
            Sub_Second => F.Second_Duration'Value (Value (I + 20 .. Value'Last - 2)),
            Leap_Second => Value (Value'Last) = '1',
            Time_Zone => 0));
   exception
      when Constraint_Error | Ada.Calendar.Time_Error =>
         raise Data_Error with "Invalid stored IMO time";
   end Read_Time;
end IMO.Backend.SQL_Values;
