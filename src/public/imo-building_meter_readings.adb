with IMO.Core.Building_Meter_Readings;
with IMO.Core.Building_Meters;

package body IMO.Building_Meter_Readings is

   procedure Require_Bound (Item : Building_Meter_Reading_Type) is
   begin
      if Item.Session = No_Session then
         raise State_Error with "Building_Meter_Reading is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Building_Meter_Reading_Type) is
   begin
      if Item.Session /= No_Session then
         raise State_Error with "Building_Meter_Reading is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Building_Meter_Reading_Type; Building_Meter : Building_Meters.Building_Meter_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      declare
         Building_Meter_Id : constant Id_Type := Building_Meter.Get_Id;
      begin
         Core.Building_Meters.Require_Building_Meter (Building_Meter_Id);
         Item.Data := (Building_Meter_Id => Building_Meter_Id, others => <>);
      end;
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Building_Meter_Reading_Type; Id : Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Building_Meter_Readings.Get_Building_Meter_Reading (Id);
      Item.Session := Session;
   end Open;

   procedure Save (Item : in out Building_Meter_Reading_Type) is
   begin
      Require_Bound (Item);
      Core.Building_Meter_Readings.Save_Building_Meter_Reading (Item.Data);
   end Save;

   procedure Delete (Item : in out Building_Meter_Reading_Type) is
   begin
      Require_Bound (Item);
      if Item.Data.Id = No_Id then
         raise State_Error with "Only a saved Building_Meter_Reading can be deleted";
      end if;
      Core.Building_Meter_Readings.Delete_Building_Meter_Reading (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
   end Delete;

   function Get_Id (Item : Building_Meter_Reading_Type) return Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Building_Meter_Id (Item : Building_Meter_Reading_Type) return Id_Type is
     (Item.Data.Building_Meter_Id);
   function Get_Date (Item : Building_Meter_Reading_Type) return Time_Type is
     (Item.Data.Date);

   procedure Set_Date (Item : in out Building_Meter_Reading_Type; Value : Time_Type) is
   begin
      Item.Data.Date := Value;
   end Set_Date;
   function Get_Value (Item : Building_Meter_Reading_Type) return Reading_Type is
     (Item.Data.Value);

   procedure Set_Value (Item : in out Building_Meter_Reading_Type; Value : Reading_Type) is
   begin
      Item.Data.Value := Value;
   end Set_Value;

   procedure Load (Item : in out Building_Meter_Reading_List_Type) is
      Data : Building_Meter_Reading_Vectors.Vector := Core.Building_Meter_Readings.Get_Building_Meter_Reading_List;
   begin
      Building_Meter_Reading_Vectors.Move (Building_Meter_Reading_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Building_Meter
     (Item : in out Building_Meter_Reading_List_Type; Building_Meter_Id : Id_Type)
   is
      Data : Building_Meter_Reading_Vectors.Vector :=
        Core.Building_Meter_Readings.Get_Building_Meter_Reading_List_From_Building_Meter_Id (Building_Meter_Id);
   begin
      Building_Meter_Reading_Vectors.Move (Building_Meter_Reading_Vectors.Vector (Item), Data);
   end Load_For_Building_Meter;

   procedure Load (Item : in out Building_Meter_Reading_List_Type; Building_Meter : Building_Meters.Building_Meter_Type) is
   begin
      Load_For_Building_Meter (Item, Building_Meter.Get_Id);
   end Load;

   procedure Load (Item : in out Building_Meter_Reading_List_Type; Building_Meter : Building_Meters.Building_Meter_Record_Type) is
   begin
      Load_For_Building_Meter (Item, Building_Meter.Id);
   end Load;

   function Count (Item : Building_Meter_Reading_List_Type) return Natural is (Natural (Item.Length));
end IMO.Building_Meter_Readings;
