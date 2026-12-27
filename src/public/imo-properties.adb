with IMO.Objects;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Core.Properties;

package body IMO.Properties is

   Empty_Record : constant Property_Record_Type := (others => <>);

   function Record_Id (Data : Property_Record_Type) return Id_Type is (Data.Id);

   package Objects is new IMO.Objects
     (Record_Type   => Property_Record_Type,
      Empty_Record  => Empty_Record,
      Entity_Name   => "Property",
      Record_Id     => Record_Id,
      Get_Record    => Core.Properties.Get_Property,
      Save_Record   => Core.Properties.Save_Property,
      Delete_Record => Core.Properties.Delete_Property);

   procedure Create (Item : in out Property_Type) is
   begin
      Objects.Require_Unbound (Item.Session);
      declare
         Session : constant Session_Type := Core.Session;
      begin
         Item.Data := (others => <>);
         Item.Session := Session;
      end;
   end Create;

   procedure Open (Item : in out Property_Type; Id : Id_Type) is
   begin
      Objects.Open (Item.Session, Item.Data, Id);
   end Open;

   procedure Save (Item : in out Property_Type) is
   begin
      Objects.Save (Item.Session, Item.Data);
   end Save;

   procedure Delete (Item : in out Property_Type) is
   begin
      Objects.Delete (Item.Session, Item.Data);
   end Delete;

   function Get_Id (Item : Property_Type) return Id_Type is
     (Objects.Get_Id (Item.Session, Item.Data));

   function Get_Name (Item : Property_Type) return String is (To_String (Item.Data.Name));

   procedure Set_Name (Item : in out Property_Type; Value : String) is
   begin
      Item.Data.Name := To_Unbounded_String (Value);
   end Set_Name;

   procedure Load (Item : in out Property_List_Type) is
      Data : Property_Vectors.Vector := Core.Properties.Get_Property_List;
   begin
      Property_Vectors.Move (Property_Vectors.Vector (Item), Data);
   end Load;

   function Count (Item : Property_List_Type) return Natural is (Natural (Item.Length));
end IMO.Properties;
