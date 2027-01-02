with NAT.GUI.Backend.Selected;
with NAT.GUI.Core.Objects;
with NAT.GUI.Core.Events;
package body NAT.GUI.Tables is
   package Objects renames NAT.GUI.Core.Objects;

   type Table_Access is access all Backend.Table_Type'Class;
   function Native (Item : Objects.Public_Object) return not null Table_Access is
     (Table_Access (Objects.Native (Item)));

   procedure Dispatch_Select (Target : in out Objects.Public_Object) is
   begin
      Table_Type'Class (Target).On_Select;
   end Dispatch_Select;

   procedure On_Select (Item : in out Table_Type) is
   begin
      null;
   end On_Select;

   procedure Dispatch_Activate (Target : in out Objects.Public_Object) is
   begin
      Table_Type'Class (Target).On_Activate;
   end Dispatch_Activate;

   procedure On_Activate (Item : in out Table_Type) is
   begin
      null;
   end On_Activate;

   procedure Create (Item : in out Table_Type;
                     Parent : in out Containers.Container_Type'Class) is
      function Factory
        (Owner : in out Backend.Object_Type'Class;
         Ids : Objects.Event_Array) return Backend.Object_Type'Class is
         Driver : constant not null access Backend.Driver_Type'Class := Backend.Selected.Driver;
      begin
         return Driver.Table_Create (Backend.Container_Type'Class (Owner), Ids (1), Ids (2));
      end Factory;
   begin
      Objects.Create_Child (Item, Parent, Factory'Access, Handlers => (1 => Dispatch_Select'Access, 2 => Dispatch_Activate'Access));
   end Create;

   procedure Dispatch_Column (Target : in out Objects.Public_Object; Index : Positive) is
   begin
      Table_Type'Class (Target).On_Column_Click (Index);
   end Dispatch_Column;

   procedure On_Column_Click (Item : in out Table_Type; Column : Positive) is
   begin
      null;
   end On_Column_Click;

   procedure Add_Column (Item : in out Table_Type; Title : String; Width : Positive := 120;
                         Clickable : Boolean := False) is
      Native_Table : constant not null Table_Access := Native (Item);
      Event : Backend.Event_Id := Backend.No_Event;
   begin
      if Clickable then
         Event := Core.Events.Register_Indexed
           (Objects.Reference (Item), Item'Unchecked_Access, Dispatch_Column'Access,
            Native_Table.Table_Column_Count + 1);
      end if;
      begin
         Native_Table.Table_Add_Column (Title, Width, Event);
      exception
         when others => Core.Events.Unregister (Event); raise;
      end;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Add_Column;

   procedure Set_Column_Title (Item : in out Table_Type; Column : Positive; Title : String) is
   begin
      Native (Item).Table_Set_Column_Title (Column, Title);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Column_Title;

   procedure Set_Column_Width (Item : in out Table_Type; Column, Width : Positive) is
   begin
      Native (Item).Table_Set_Column_Width (Column, Width);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Column_Width;

   procedure Add_Row (Item : in out Table_Type; Cells : Cell_Array) is
   begin
      Native (Item).Table_Add_Row (Backend.Cell_Array (Cells));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Add_Row;

   procedure Set_Row_Background (Item : in out Table_Type; Row : Positive; Color : Styles.Color_Type) is
   begin
      Native (Item).Table_Set_Row_Background
        (Row, (Backend.Color_Component (Color.Red),
               Backend.Color_Component (Color.Green),
               Backend.Color_Component (Color.Blue)));
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Row_Background;

   procedure Remove_Row (Item : in out Table_Type; Row : Positive) is
   begin
      Native (Item).Table_Remove_Row (Row);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Remove_Row;

   procedure Set_Cell (Item : in out Table_Type; Row, Column : Positive; Text : String) is
   begin
      Native (Item).Table_Set_Cell (Row, Column, Text);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Set_Cell;

   function Get_Cell (Item : Table_Type; Row, Column : Positive) return String is
   begin
      return Native (Item).Table_Get_Cell (Row, Column);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Get_Cell;

   procedure Clear (Item : in out Table_Type) is
   begin
      Native (Item).Table_Clear;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Clear;

   function Row_Count (Item : Table_Type) return Natural is
   begin
      return Native (Item).Table_Row_Count;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Row_Count;

   function Column_Count (Item : Table_Type) return Natural is
   begin
      return Native (Item).Table_Column_Count;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Column_Count;

   procedure Select_Row (Item : in out Table_Type; Row : Natural) is
   begin
      Native (Item).Table_Select_Row (Row);
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Select_Row;

   function Selected_Row (Item : Table_Type) return Natural is
   begin
      return Native (Item).Table_Selected_Row;
   exception
      when E : Backend.Backend_Error => Objects.Raise_Public (E);
   end Selected_Row;
end NAT.GUI.Tables;
