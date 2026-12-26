with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Units;
with IMO.Core.Buildings;

package body IMO.Units is

   procedure Require_Bound (Item : Unit_Type) is
   begin
      if Item.Session = No_Session then
         raise State_Error with "Unit is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Unit_Type) is
   begin
      if Item.Session /= No_Session then
         raise State_Error with "Unit is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Unit_Type; Building : Buildings.Building_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      declare
         Building_Id : constant Id_Type := Building.Get_Id;
      begin
         Core.Buildings.Require_Building (Building_Id);
         Item.Data := (Building_Id => Building_Id, others => <>);
      end;
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Unit_Type; Id : Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Units.Get_Unit (Id);
      Item.Session := Session;
   end Open;

   procedure Save (Item : in out Unit_Type) is
   begin
      Require_Bound (Item);
      Core.Units.Save_Unit (Item.Data);
   end Save;

   procedure Delete (Item : in out Unit_Type) is
   begin
      Require_Bound (Item);
      if Item.Data.Id = No_Id then
         raise State_Error with "Only a saved Unit can be deleted";
      end if;
      Core.Units.Delete_Unit (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
   end Delete;

   function Get_State (Item : Unit_Type) return State_Type is
   begin
      if Item.Session = No_Session then
         return Unbound;
      end if;
      Core.Require_Session (Item.Session);
      if Item.Data.Id = No_Id then
         return New_Object;
      else
         return Existing;
      end if;
   end Get_State;

   function Get_Id (Item : Unit_Type) return Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Building_Id (Item : Unit_Type) return Id_Type is
     (Item.Data.Building_Id);
   function Get_Name (Item : Unit_Type) return String is (To_String (Item.Data.Name));
   function Get_Area (Item : Unit_Type) return Area_Type is (Item.Data.Area);
   function Get_Floor (Item : Unit_Type) return Integer is (Item.Data.Floor);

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
