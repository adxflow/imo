with NAT.Core.Lifetime;
with NAT.Backend;
with System;
with System.Address_To_Access_Conversions;

package body NAT.Tables is
   package Targets is new System.Address_To_Access_Conversions (Table_Type'Class);

   procedure Dispatch_Select (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Select;
   end Dispatch_Select;

   procedure Dispatch_Activate (Item : System.Address) is
   begin
      Targets.To_Pointer (Item).all.On_Activate;
   end Dispatch_Activate;

   procedure On_Select (Item : in out Table_Type) is
   begin
      null;
   end On_Select;

   procedure On_Activate (Item : in out Table_Type) is
   begin
      null;
   end On_Activate;

   procedure Create (Item : in out Table_Type;
                     Parent : in out Containers.Container_Type'Class) is
   begin
      Core.Lifetime.Create (Item'Address, Parent'Address, Backend.Table,
                            On_Click => Dispatch_Select'Access,
                            On_Activate => Dispatch_Activate'Access);
   end Create;

   procedure Add_Column (Item : in out Table_Type; Title : String; Width : Positive := 120) is
   begin
      Core.Lifetime.Table_Add_Column (Item'Address, Title, Width);
   end Add_Column;

   procedure Set_Column_Width (Item : in out Table_Type; Column, Width : Positive) is
   begin
      Core.Lifetime.Table_Set_Column_Width (Item'Address, Column, Width);
   end Set_Column_Width;

   procedure Add_Row (Item : in out Table_Type; Cells : Cell_Array) is
   begin
      Core.Lifetime.Table_Add_Row (Item'Address, Cells);
   end Add_Row;

   procedure Remove_Row (Item : in out Table_Type; Row : Positive) is
   begin
      Core.Lifetime.Table_Remove_Row (Item'Address, Row);
   end Remove_Row;

   procedure Set_Cell (Item : in out Table_Type; Row, Column : Positive; Text : String) is
   begin
      Core.Lifetime.Table_Set_Cell (Item'Address, Row, Column, Text);
   end Set_Cell;

   function Get_Cell (Item : Table_Type; Row, Column : Positive) return String is
   begin
      return Core.Lifetime.Table_Get_Cell (Item'Address, Row, Column);
   end Get_Cell;

   procedure Clear (Item : in out Table_Type) is
   begin
      Core.Lifetime.Table_Clear (Item'Address);
   end Clear;

   function Row_Count (Item : Table_Type) return Natural is
   begin
      return Core.Lifetime.Table_Row_Count (Item'Address);
   end Row_Count;

   function Column_Count (Item : Table_Type) return Natural is
   begin
      return Core.Lifetime.Table_Column_Count (Item'Address);
   end Column_Count;

   procedure Select_Row (Item : in out Table_Type; Row : Natural) is
   begin
      Core.Lifetime.Table_Select_Row (Item'Address, Row);
   end Select_Row;

   function Selected_Row (Item : Table_Type) return Natural is
   begin
      return Core.Lifetime.Table_Selected_Row (Item'Address);
   end Selected_Row;

end NAT.Tables;
