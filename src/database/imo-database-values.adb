with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;
with NAT.Database.Backend;

package body IMO.Database.Values is
   procedure Bind (DB : in out Statement_Type'Class; Index : Positive; Value : Id_Type;
                   Null_If_Unassigned : Boolean := False) is
   begin
      if Null_If_Unassigned and then Value = No_Id then
         DB.Set_Null (Index);
      else
         DB.Set (Index, NAT.Database.Backend.Integer_Type (Value));
      end if;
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
   begin
      DB.Set (Index, NAT.Database.Backend.Time_Type (Value));
   end Bind;

   function Read_Optional_Id (DB : Statement_Type'Class; Column : Positive) return Id_Type is
     (if DB.Is_Null (Column) then No_Id else Read_Id (DB, Column));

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
