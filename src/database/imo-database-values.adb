with Ada.Calendar.Formatting;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with NAT.Database.Backend;

package body IMO.Database.Values is
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Id_Type) is
   begin
      DB.Set (Index, NAT.Database.Backend.Integer_Type (Value));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Integer) is
   begin
      DB.Set (Index, NAT.Database.Backend.Integer_Type (Value));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Boolean) is
   begin
      DB.Set (Index, NAT.Database.Backend.Boolean_Type (Value));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Unbounded_String) is
   begin
      DB.Set (Index, NAT.Database.Backend.Text_Type (To_String (Value)));
   end Bind;

   -- Fixed-point images contain exactly the type's delta precision; trim the
   -- sign space and use NAT.Database text, never binary floating point.
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Model.Types.Area_Type) is
   begin
      DB.Set (Index, NAT.Database.Backend.Text_Type (Trim (Model.Types.Area_Type'Image (Value), Both)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Model.Types.Amount_Type) is
   begin
      DB.Set (Index, NAT.Database.Backend.Text_Type (Trim (Model.Types.Amount_Type'Image (Value), Both)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Reading_Type) is
   begin
      DB.Set (Index, NAT.Database.Backend.Text_Type (Trim (Reading_Type'Image (Value), Both)));
   end Bind;

   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Time_Type) is
      package F renames Ada.Calendar.Formatting;
      Y : Ada.Calendar.Year_Number;
      M : Ada.Calendar.Month_Number;
      D : Ada.Calendar.Day_Number;
      H : F.Hour_Number;
      Min : F.Minute_Number;
      Sec : F.Second_Number;
      Fraction : F.Second_Duration;
      Leap : Boolean;
   begin
      -- Preserve IMO's exact timestamp format: the SQLite representation
      -- has no leap-second flag. Reject rather than silently lose it.
      F.Split (NAT.Database.Backend.Time_Type (Value), Y, M, D, H, Min, Sec, Fraction, Leap, Time_Zone => 0);
      if Leap then
         raise NAT.Database.Backend.Statement_Error with
           "SQLite timestamps cannot represent leap seconds";
      end if;
      DB.Set (Index, NAT.Database.Backend.Time_Type (Value));
   end Bind;

   function Read_Id (DB : Statement_Type'Class; Column : Positive) return Id_Type is
     (Id_Type (NAT.Database.Backend.Integer_Type'(DB.Get (Column))));

   function Read_Integer (DB : Statement_Type'Class; Column : Positive) return Integer is
     (Integer (NAT.Database.Backend.Integer_Type'(DB.Get (Column))));

   function Read_Boolean (DB : Statement_Type'Class; Column : Positive) return Boolean is
     (NAT.Database.Backend.Boolean_Type'(DB.Get (Column)));

   function Read_Text (DB : Statement_Type'Class; Column : Positive) return Unbounded_String is
     (To_Unbounded_String (NAT.Database.Backend.Text_Type'(DB.Get (Column))));

   function Read_Area (DB : Statement_Type'Class; Column : Positive) return Model.Types.Area_Type is
   begin
      declare
         Text : constant NAT.Database.Backend.Text_Type := DB.Get (Column);
         Value : constant Model.Types.Area_Type := Model.Types.Area_Type'Value (Text);
      begin
         if Text /= Trim (Model.Types.Area_Type'Image (Value), Both) then
            raise Data_Error with "Noncanonical stored area";
         end if;
         return Value;
      end;
   exception
      when Constraint_Error =>
         raise Data_Error with "Invalid stored area";
   end Read_Area;

   function Read_Amount (DB : Statement_Type'Class; Column : Positive) return Model.Types.Amount_Type is
   begin
      declare
         Text : constant NAT.Database.Backend.Text_Type := DB.Get (Column);
         Value : constant Model.Types.Amount_Type := Model.Types.Amount_Type'Value (Text);
      begin
         if Text /= Trim (Model.Types.Amount_Type'Image (Value), Both) then
            raise Data_Error with "Noncanonical stored amount";
         end if;
         return Value;
      end;
   exception
      when Constraint_Error =>
         raise Data_Error with "Invalid stored amount";
   end Read_Amount;

   function Read_Reading (DB : Statement_Type'Class; Column : Positive) return Reading_Type is
   begin
      declare
         Text : constant NAT.Database.Backend.Text_Type := DB.Get (Column);
         Value : constant Reading_Type := Reading_Type'Value (Text);
      begin
         if Text /= Trim (Reading_Type'Image (Value), Both) then
            raise Data_Error with "Noncanonical stored reading";
         end if;
         return Value;
      end;
   exception
      when Constraint_Error =>
         raise Data_Error with "Invalid stored reading";
   end Read_Reading;

   function Read_Time (DB : Statement_Type'Class; Column : Positive) return Time_Type is
     (Time_Type (NAT.Database.Backend.Time_Type'(DB.Get (Column))));
end IMO.Database.Values;
