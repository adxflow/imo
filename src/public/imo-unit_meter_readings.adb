with IMO.Core.Unit_Meter_Readings;
with IMO.Core.Unit_Meters;

package body IMO.Unit_Meter_Readings is

   procedure Require_Bound (Item : Unit_Meter_Reading_Type) is
   begin
      if Item.Session = No_Session then
         raise State_Error with "Unit_Meter_Reading is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Unit_Meter_Reading_Type) is
   begin
      if Item.Session /= No_Session then
         raise State_Error with "Unit_Meter_Reading is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Unit_Meter_Reading_Type; Unit_Meter : Unit_Meters.Unit_Meter_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      declare
         Unit_Meter_Id : constant Id_Type := Unit_Meter.Get_Id;
      begin
         Core.Unit_Meters.Require_Unit_Meter (Unit_Meter_Id);
         Item.Data := (Unit_Meter_Id => Unit_Meter_Id, others => <>);
      end;
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Unit_Meter_Reading_Type; Id : Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Unit_Meter_Readings.Get_Unit_Meter_Reading (Id);
      Item.Session := Session;
   end Open;

   procedure Save (Item : in out Unit_Meter_Reading_Type) is
   begin
      Require_Bound (Item);
      Core.Unit_Meter_Readings.Save_Unit_Meter_Reading (Item.Data);
   end Save;

   procedure Delete (Item : in out Unit_Meter_Reading_Type) is
   begin
      Require_Bound (Item);
      if Item.Data.Id = No_Id then
         raise State_Error with "Only a saved Unit_Meter_Reading can be deleted";
      end if;
      Core.Unit_Meter_Readings.Delete_Unit_Meter_Reading (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
   end Delete;

   function Get_Id (Item : Unit_Meter_Reading_Type) return Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Unit_Meter_Id (Item : Unit_Meter_Reading_Type) return Id_Type is
     (Item.Data.Unit_Meter_Id);
   function Get_Date (Item : Unit_Meter_Reading_Type) return Time_Type is
     (Item.Data.Date);

   procedure Set_Date (Item : in out Unit_Meter_Reading_Type; Value : Time_Type) is
   begin
      Item.Data.Date := Value;
   end Set_Date;
   function Get_Value (Item : Unit_Meter_Reading_Type) return Reading_Type is
     (Item.Data.Value);

   procedure Set_Value (Item : in out Unit_Meter_Reading_Type; Value : Reading_Type) is
   begin
      Item.Data.Value := Value;
   end Set_Value;

   procedure Load (Item : in out Unit_Meter_Reading_List_Type) is
      Data : Unit_Meter_Reading_Vectors.Vector := Core.Unit_Meter_Readings.Get_Unit_Meter_Reading_List;
   begin
      Unit_Meter_Reading_Vectors.Move (Unit_Meter_Reading_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Unit_Meter
     (Item : in out Unit_Meter_Reading_List_Type; Unit_Meter_Id : Id_Type)
   is
      Data : Unit_Meter_Reading_Vectors.Vector :=
        Core.Unit_Meter_Readings.Get_Unit_Meter_Reading_List_From_Unit_Meter_Id (Unit_Meter_Id);
   begin
      Unit_Meter_Reading_Vectors.Move (Unit_Meter_Reading_Vectors.Vector (Item), Data);
   end Load_For_Unit_Meter;

   procedure Load (Item : in out Unit_Meter_Reading_List_Type; Unit_Meter : Unit_Meters.Unit_Meter_Type) is
   begin
      Load_For_Unit_Meter (Item, Unit_Meter.Get_Id);
   end Load;

   procedure Load (Item : in out Unit_Meter_Reading_List_Type; Unit_Meter : Unit_Meters.Unit_Meter_Record_Type) is
   begin
      Load_For_Unit_Meter (Item, Unit_Meter.Id);
   end Load;

   function Count (Item : Unit_Meter_Reading_List_Type) return Natural is (Natural (Item.Length));
end IMO.Unit_Meter_Readings;
