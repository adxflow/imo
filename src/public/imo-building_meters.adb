with IMO.Objects;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Building_Meters;
with IMO.Core.Buildings;
with IMO.Core.Metertypes;

package body IMO.Building_Meters is

   Empty_Record : constant Building_Meter_Record_Type := (others => <>);

   function Record_Id (Data : Building_Meter_Record_Type) return Id_Type is (Data.Id);

   package Objects is new IMO.Objects
     (Record_Type   => Building_Meter_Record_Type,
      Empty_Record  => Empty_Record,
      Entity_Name   => "Building_Meter",
      Record_Id     => Record_Id,
      Get_Record    => Core.Building_Meters.Get_Building_Meter,
      Save_Record   => Core.Building_Meters.Save_Building_Meter,
      Delete_Record => Core.Building_Meters.Delete_Building_Meter);

   procedure Create (Item : in out Building_Meter_Type; Building : Buildings.Building_Type; Metertype : Metertypes.Metertype_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Objects.Require_Unbound (Item.Session);
      declare
         Building_Id : constant Id_Type := Building.Get_Id;
         Metertype_Id : constant Id_Type := Metertype.Get_Id;
      begin
         Core.Buildings.Require_Building (Building_Id);
         Core.Metertypes.Require_Metertype (Metertype_Id);
         Item.Data := (Building_Id => Building_Id, Metertype_Id => Metertype_Id, others => <>);
      end;
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Building_Meter_Type; Id : Id_Type) is
   begin
      Objects.Open (Item.Session, Item.Data, Id);
   end Open;

   procedure Save (Item : in out Building_Meter_Type) is
   begin
      Objects.Save (Item.Session, Item.Data);
   end Save;

   procedure Delete (Item : in out Building_Meter_Type) is
   begin
      Objects.Delete (Item.Session, Item.Data);
   end Delete;

   function Get_Id (Item : Building_Meter_Type) return Id_Type is
     (Objects.Get_Id (Item.Session, Item.Data));

   function Get_Building_Id (Item : Building_Meter_Type) return Id_Type is
     (Item.Data.Building_Id);
   function Get_Metertype_Id (Item : Building_Meter_Type) return Id_Type is
     (Item.Data.Metertype_Id);
   function Get_Number (Item : Building_Meter_Type) return String is
     (To_String (Item.Data.Number));

   procedure Set_Number (Item : in out Building_Meter_Type; Value : String) is
   begin
      Item.Data.Number := To_Unbounded_String (Value);
   end Set_Number;
   function Get_Installed_At (Item : Building_Meter_Type) return Time_Type is
     (Item.Data.Installed_At);

   procedure Set_Installed_At (Item : in out Building_Meter_Type; Value : Time_Type) is
   begin
      Item.Data.Installed_At := Value;
   end Set_Installed_At;
   function Get_Removed_At (Item : Building_Meter_Type) return Time_Type is
     (Item.Data.Removed_At);

   procedure Set_Removed_At (Item : in out Building_Meter_Type; Value : Time_Type) is
   begin
      Item.Data.Removed_At := Value;
   end Set_Removed_At;
   function Get_Info (Item : Building_Meter_Type) return String is
     (To_String (Item.Data.Info));

   procedure Set_Info (Item : in out Building_Meter_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Load (Item : in out Building_Meter_List_Type) is
      Data : Building_Meter_Vectors.Vector := Core.Building_Meters.Get_Building_Meter_List;
   begin
      Building_Meter_Vectors.Move (Building_Meter_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Building
     (Item : in out Building_Meter_List_Type; Building_Id : Id_Type)
   is
      Data : Building_Meter_Vectors.Vector :=
        Core.Building_Meters.Get_Building_Meter_List_From_Building_Id (Building_Id);
   begin
      Building_Meter_Vectors.Move (Building_Meter_Vectors.Vector (Item), Data);
   end Load_For_Building;

   procedure Load (Item : in out Building_Meter_List_Type; Building : Buildings.Building_Type) is
   begin
      Load_For_Building (Item, Building.Get_Id);
   end Load;

   procedure Load (Item : in out Building_Meter_List_Type; Building : Buildings.Building_Record_Type) is
   begin
      Load_For_Building (Item, Building.Id);
   end Load;

   function Count (Item : Building_Meter_List_Type) return Natural is (Natural (Item.Length));
end IMO.Building_Meters;
