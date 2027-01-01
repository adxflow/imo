with IMO.Types; use IMO.Types;
with IMO.GUI.Components.Style;
with IMO.GUI.Components.Utils;

package body IMO.GUI.Components.Selector is
   use Ada.Strings.Unbounded;

   procedure Create (Item : in out Selector_Field_Type;
                     Parent : in out NAT.GUI.Panels.Panel_Type; Caption : String) is
   begin
      IMO.GUI.Components.Style.Add_Selector (Parent, Item.Panel, Item.Label, Item.Input, Caption);
      Item.Caption := To_Unbounded_String (Caption);
      Item.Items.Clear;
      Item.Invalid := False;
   end Create;

   procedure Add_Item (Item : in out Selector_Field_Type; Id : Id_Type; Caption : String) is
   begin
      -- No_Id is reserved for an empty selection. Actual IDs are not row indices.
      if Id = No_Id then
         raise Constraint_Error with "Selector item must have an identity";
      end if;
      for Choice of Item.Items loop
         if Choice.Id = Id then
            raise Constraint_Error with "Duplicate selector identity";
         end if;
      end loop;
      Item.Items.Append (Selection_Record_Type'(Id, To_Unbounded_String (Caption)));
      begin
         Item.Input.Add_Item (Caption);
      exception
         when others =>
            Item.Items.Delete_Last;
            raise;
      end;
   end Add_Item;

   procedure Clear (Item : in out Selector_Field_Type) is
   begin
      Item.Input.Clear;
      Item.Items.Clear;
   end Clear;

   function Count (Item : Selector_Field_Type) return Natural is
     (Natural (Item.Items.Length));

   function Get_Id (Item : Selector_Field_Type) return Id_Type is
      Row : constant Natural := Item.Input.Get_Selected;
   begin
      if Row = 0 or else Row > Item.Count then
         return No_Id;
      end if;
      return Item.Items.Element (Positive (Row)).Id;
   end Get_Id;

   procedure Set_Id (Item : in out Selector_Field_Type; Id : Id_Type) is
   begin
      for I in Item.Items.First_Index .. Item.Items.Last_Index loop
         if Item.Items.Element (I).Id = Id then
            Item.Input.Set_Selected (I);
            return;
         end if;
      end loop;
      Item.Input.Set_Selected (0);
   end Set_Id;

   procedure Select_Only_Item (Item : in out Selector_Field_Type) is
   begin
      Item.Input.Set_Selected (if Item.Count = 1 then 1 else 0);
   end Select_Only_Item;

   function Get_Caption (Item : Selector_Field_Type; Id : Id_Type) return String is
   begin
      for Choice of Item.Items loop
         if Choice.Id = Id then
            return To_String (Choice.Caption);
         end if;
      end loop;
      return "#" & IMO.GUI.Components.Utils.Image (Id);
   end Get_Caption;

   procedure Set_Error (Item : in out Selector_Field_Type; Message : String) is
   begin
      IMO.GUI.Components.Style.Set_Field_Message (Item.Label, To_String (Item.Caption), Message);
      Item.Invalid := True;
   end Set_Error;

   procedure Clear_Error (Item : in out Selector_Field_Type) is
   begin
      IMO.GUI.Components.Style.Set_Field_Message (Item.Label, To_String (Item.Caption));
      Item.Invalid := False;
   end Clear_Error;

   function Has_Error (Item : Selector_Field_Type) return Boolean is (Item.Invalid);
end IMO.GUI.Components.Selector;
