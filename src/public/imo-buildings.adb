with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Buildings;
with IMO.Core.Properties;

package body IMO.Buildings is

   procedure Require_Bound (Item : Building_Type) is
   begin
      if Item.State = Unbound then
         raise State_Error with "Building is unbound";
      end if;
      Core.Require_Session (Item.Session);
   end Require_Bound;

   procedure Require_Unbound (Item : Building_Type) is
   begin
      if Item.State /= Unbound then
         raise State_Error with "Building is already bound";
      end if;
   end Require_Unbound;

   procedure Create (Item : in out Building_Type; Property : Properties.Property_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      declare
         Property_Id : constant Properties.Property_Id_Type := Property.Get_Id;
      begin
         Core.Properties.Require_Property (Property_Id);
         Item.Data := (Property_Id => Property_Id, others => <>);
      end;
      Item.Session := Session;
      Item.State := New_Object;
   end Create;

   procedure Open (Item : in out Building_Type; Id : Building_Id_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Require_Unbound (Item);
      Item.Data := Core.Buildings.Get_Building (Id);
      Item.Session := Session;
      Item.State := Existing;
   end Open;

   procedure Save (Item : in out Building_Type) is
   begin
      Require_Bound (Item);
      Core.Buildings.Save_Building (Item.Data);
      Item.State := Existing;
   end Save;

   procedure Delete (Item : in out Building_Type) is
   begin
      Require_Bound (Item);
      if Item.State /= Existing then
         raise State_Error with "Only a saved Building can be deleted";
      end if;
      Core.Buildings.Delete_Building (Item.Data.Id);
      Item.Data := (others => <>);
      Item.Session := No_Session;
      Item.State := Unbound;
   end Delete;

   function Get_Id (Item : Building_Type) return Building_Id_Type is
   begin
      Require_Bound (Item);
      return Item.Data.Id;
   end Get_Id;

   function Get_Property_Id (Item : Building_Type) return Properties.Property_Id_Type is
     (Item.Data.Get_Property_Id);
   function Get_Name (Item : Building_Type) return String is (Item.Data.Get_Name);
   function Get_Street (Item : Building_Type) return String is (Item.Data.Get_Street);
   function Get_Postal_Code (Item : Building_Type) return String is (Item.Data.Get_Postal_Code);
   function Get_City (Item : Building_Type) return String is (Item.Data.Get_City);

   procedure Set_Name (Item : in out Building_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Set_Street (Item : in out Building_Type; Value : String) is
   begin
      Item.Data.Street := To_Unbounded_String (Value);
   end Set_Street;

   procedure Set_Postal_Code (Item : in out Building_Type; Value : String) is
   begin
      Item.Data.Postal_Code := To_Unbounded_String (Value);
   end Set_Postal_Code;

   procedure Set_City (Item : in out Building_Type; Value : String) is
   begin
      Item.Data.City := To_Unbounded_String (Value);
   end Set_City;

   procedure Load (Item : in out Building_List_Type) is
      Data : Building_Vectors.Vector := Core.Buildings.Get_Building_List;
   begin
      Building_Vectors.Move (Building_Vectors.Vector (Item), Data);
   end Load;

   procedure Load_For_Property
     (Item : in out Building_List_Type; Property_Id : Properties.Property_Id_Type)
   is
      Data : Building_Vectors.Vector := Core.Buildings.Get_Building_List_From_Property_Id (Property_Id);
   begin
      Building_Vectors.Move (Building_Vectors.Vector (Item), Data);
   end Load_For_Property;

   procedure Load (Item : in out Building_List_Type; Property : Properties.Property_Type) is
   begin
      Load_For_Property (Item, Property.Get_Id);
   end Load;

   procedure Load (Item : in out Building_List_Type; Property : Properties.Property_Record_Type) is
   begin
      Load_For_Property (Item, Property.Get_Id);
   end Load;

   function Count (Item : Building_List_Type) return Natural is (Natural (Item.Length));
end IMO.Buildings;
