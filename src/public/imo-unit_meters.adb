with IMO.Objects;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Unit_Meters;
with IMO.Core.Units;
with IMO.Core.Metertypes;

package body IMO.Unit_Meters is

   Empty_Record : constant Unit_Meter_Record_Type := (others => <>);

   function Record_Id (Data : Unit_Meter_Record_Type) return Id_Type is (Data.Id);

   package Objects is new IMO.Objects
     (Record_Type   => Unit_Meter_Record_Type,
      Empty_Record  => Empty_Record,
      Entity_Name   => "Unit_Meter",
      Record_Id     => Record_Id,
      Get_Record    => Core.Unit_Meters.Get_Unit_Meter,
      Save_Record   => Core.Unit_Meters.Save_Unit_Meter,
      Delete_Record => Core.Unit_Meters.Delete_Unit_Meter);

   procedure Create (Item : in out Unit_Meter_Type; Unit : Units.Unit_Type; Metertype : Metertypes.Metertype_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Objects.Require_Unbound (Item.Session);
      declare
         Unit_Id : constant Id_Type := Unit.Get_Id;
         Metertype_Id : constant Id_Type := Metertype.Get_Id;
      begin
         Core.Units.Require_Unit (Unit_Id);
         Core.Metertypes.Require_Metertype (Metertype_Id);
         Item.Data := (Unit_Id => Unit_Id, Metertype_Id => Metertype_Id, others => <>);
      end;
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Unit_Meter_Type; Id : Id_Type) is
   begin
      Objects.Open (Item.Session, Item.Data, Id);
   end Open;

   procedure Save (Item : in out Unit_Meter_Type) is
   begin
      Objects.Save (Item.Session, Item.Data);
   end Save;

   procedure Delete (Item : in out Unit_Meter_Type) is
   begin
      Objects.Delete (Item.Session, Item.Data);
   end Delete;

   function Get_Id (Item : Unit_Meter_Type) return Id_Type is
     (Objects.Get_Id (Item.Session, Item.Data));

   function Get_Unit_Id (Item : Unit_Meter_Type) return Id_Type is
     (Item.Data.Unit_Id);
   function Get_Metertype_Id (Item : Unit_Meter_Type) return Id_Type is
     (Item.Data.Metertype_Id);
   function Get_Number (Item : Unit_Meter_Type) return String is
     (To_String (Item.Data.Number));

   procedure Set_Number (Item : in out Unit_Meter_Type; Value : String) is
   begin
      Item.Data.Number := To_Unbounded_String (Value);
   end Set_Number;
   function Get_Installed_At (Item : Unit_Meter_Type) return Time_Type is
     (Item.Data.Installed_At);

   procedure Set_Installed_At (Item : in out Unit_Meter_Type; Value : Time_Type) is
   begin
      Item.Data.Installed_At := Value;
   end Set_Installed_At;
   function Get_Removed_At (Item : Unit_Meter_Type) return Time_Type is
     (Item.Data.Removed_At);

   procedure Set_Removed_At (Item : in out Unit_Meter_Type; Value : Time_Type) is
   begin
      Item.Data.Removed_At := Value;
   end Set_Removed_At;
   function Get_Info (Item : Unit_Meter_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Info (Item : in out Unit_Meter_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Load (Item : in out Unit_Meter_List_Type) is
      Data : Unit_Meter_Vectors.Vector := Core.Unit_Meters.Get_Unit_Meter_List;
   begin
      Unit_Meter_Vectors.Move (Unit_Meter_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Unit
     (Item : in out Unit_Meter_List_Type; Unit_Id : Id_Type)
   is
      Data : Unit_Meter_Vectors.Vector :=
        Core.Unit_Meters.Get_Unit_Meter_List_From_Unit_Id (Unit_Id);
   begin
      Unit_Meter_Vectors.Move (Unit_Meter_Vectors.Vector (Item), Data);
   end Load_For_Unit;

   procedure Load (Item : in out Unit_Meter_List_Type; Unit : Units.Unit_Type) is
   begin
      Load_For_Unit (Item, Unit.Get_Id);
   end Load;

   procedure Load (Item : in out Unit_Meter_List_Type; Unit : Units.Unit_Record_Type) is
   begin
      Load_For_Unit (Item, Unit.Id);
   end Load;

   function Count (Item : Unit_Meter_List_Type) return Natural is (Natural (Item.Length));
end IMO.Unit_Meters;
