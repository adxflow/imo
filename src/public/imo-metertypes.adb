with IMO.Objects;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Metertypes;

package body IMO.Metertypes is

   Empty_Record : constant Metertype_Record_Type := (others => <>);

   function Record_Id (Data : Metertype_Record_Type) return Id_Type is (Data.Id);

   package Objects is new IMO.Objects
     (Record_Type   => Metertype_Record_Type,
      Empty_Record  => Empty_Record,
      Entity_Name   => "Metertype",
      Record_Id     => Record_Id,
      Get_Record    => Core.Metertypes.Get_Metertype,
      Save_Record   => Core.Metertypes.Save_Metertype,
      Delete_Record => Core.Metertypes.Delete_Metertype);

   procedure Create (Item : in out Metertype_Type) is
      Session : constant Session_Type := Core.Session;
   begin
      Objects.Require_Unbound (Item.Session);
      Item.Data := (others => <>);
      Item.Session := Session;
   end Create;

   procedure Open (Item : in out Metertype_Type; Id : Id_Type) is
   begin
      Objects.Open (Item.Session, Item.Data, Id);
   end Open;

   procedure Save (Item : in out Metertype_Type) is
   begin
      Objects.Save (Item.Session, Item.Data);
   end Save;

   procedure Delete (Item : in out Metertype_Type) is
   begin
      Objects.Delete (Item.Session, Item.Data);
   end Delete;

   function Get_Id (Item : Metertype_Type) return Id_Type is
     (Objects.Get_Id (Item.Session, Item.Data));

   function Get_Name (Item : Metertype_Type) return String is
     (To_String (Item.Data.Name));

   procedure Set_Name (Item : in out Metertype_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;
   function Get_Unit (Item : Metertype_Type) return String is
     (To_String (Item.Data.Unit));

   procedure Set_Unit (Item : in out Metertype_Type; Value : String) is
   begin
      Item.Data.Unit := To_Unbounded_String (Value);
   end Set_Unit;

   procedure Load (Item : in out Metertype_List_Type) is
      Data : Metertype_Vectors.Vector := Core.Metertypes.Get_Metertype_List;
   begin
      Metertype_Vectors.Move (Metertype_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Metertype_List_Type) return Natural is (Natural (Item.Length));
end IMO.Metertypes;
