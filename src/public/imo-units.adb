with IMO.Objects;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Units;
with IMO.Core.Buildings;

package body IMO.Units is

   Empty_Record : constant Unit_Record_Type := (others => <>);

   function Record_Id (Data : Unit_Record_Type) return Id_Type is (Data.Id);

   package Objects is new IMO.Objects
     (Record_Type   => Unit_Record_Type,
      Empty_Record  => Empty_Record,
      Entity_Name   => "Unit",
      Record_Id     => Record_Id,
      Get_Record    => Core.Units.Get_Unit,
      Save_Record   => Core.Units.Save_Unit,
      Delete_Record => Core.Units.Delete_Unit);

   procedure Create (Item : in out Unit_Type; Building : Buildings.Building_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Objects.Require_Unbound (Item.Session);
      declare
         Building_Id : constant Id_Type := Building.Get_Id;
      begin
         Core.Buildings.Require_Building (Building_Id);
         Item.Data := (Building_Id => Building_Id, others => <>);
      end;
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Unit_Type; Id : Id_Type) is
   begin
      Objects.Open (Item.Session, Item.Data, Id);
   end Open;

   procedure Save (Item : in out Unit_Type) is
   begin
      Objects.Save (Item.Session, Item.Data);
   end Save;

   procedure Delete (Item : in out Unit_Type) is
   begin
      Objects.Delete (Item.Session, Item.Data);
   end Delete;

   function Get_Id (Item : Unit_Type) return Id_Type is
     (Objects.Get_Id (Item.Session, Item.Data));

   function Get_Building_Id (Item : Unit_Type) return Id_Type is
     (Item.Data.Building_Id);
   function Get_Name (Item : Unit_Type) return String is (To_String (Item.Data.Name));
   function Get_Area (Item : Unit_Type) return Area_Type is (Item.Data.Area);
   function Get_Floor (Item : Unit_Type) return Integer is (Item.Data.Floor);
   function Get_Info (Item : Unit_Type) return String is (To_String (Item.Data.Info));

   procedure Set_Name (Item : in out Unit_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Area (Item : in out Unit_Type; Value : Area_Type) is
   begin
      Item.Data.Area := Value;
   end Set_Area;

   procedure Set_Floor (Item : in out Unit_Type; Value : Integer) is
   begin
      Item.Data.Floor := Value;
   end Set_Floor;

   procedure Set_Info (Item : in out Unit_Type; Value : String) is
   begin
      Item.Data.Info := To_Unbounded_String (Value);
   end Set_Info;

   procedure Load (Item : in out Unit_List_Type) is
      Data : Unit_Vectors.Vector := Core.Units.Get_Unit_List;
   begin
      Unit_Vectors.Move (Unit_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Building
     (Item : in out Unit_List_Type; Building_Id : Id_Type)
   is
      Data : Unit_Vectors.Vector := Core.Units.Get_Unit_List_From_Building_Id (Building_Id);
   begin
      Unit_Vectors.Move (Unit_Vectors.Vector (Item), Data);
   end Load_For_Building;

   procedure Load (Item : in out Unit_List_Type; Building : Buildings.Building_Type) is
   begin
      Load_For_Building (Item, Building.Get_Id);
   end Load;

   procedure Load (Item : in out Unit_List_Type; Building : Buildings.Building_Record_Type) is
   begin
      Load_For_Building (Item, Building.Id);
   end Load;

   function Count (Item : Unit_List_Type) return Natural is (Natural (Item.Length));
end IMO.Units;
