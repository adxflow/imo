with Ada.Strings.Unbounded;
with NAT.GUI.Containers;
with NAT.GUI.Widgets;
with NAT.GUI.Styles;

package NAT.GUI.Tables is
   type Table_Type is new Widgets.Widget_Type with private;
   type Cell_Array is array (Positive range <>) of Ada.Strings.Unbounded.Unbounded_String;
   -- Rows and columns are 1-based. Zero means no selected row.
   No_Row : constant Natural := 0;

   procedure Create (Item : in out Table_Type;
                     Parent : in out Containers.Container_Type'Class)
     with Post => Item.Is_Alive;
   -- Add columns while the table has no rows. Clear preserves columns.
   procedure Add_Column (Item : in out Table_Type; Title : String; Width : Positive := 120;
                         Clickable : Boolean := False);
   procedure Set_Column_Title (Item : in out Table_Type; Column : Positive; Title : String);
   procedure Set_Column_Width (Item : in out Table_Type; Column, Width : Positive);
   procedure Add_Row (Item : in out Table_Type; Cells : Cell_Array);
   -- The row owns its background until it is removed or the table is cleared.
   procedure Set_Row_Background (Item : in out Table_Type; Row : Positive; Color : Styles.Color_Type);
   procedure Remove_Row (Item : in out Table_Type; Row : Positive);
   procedure Set_Cell (Item : in out Table_Type; Row, Column : Positive; Text : String);
   function Get_Cell (Item : Table_Type; Row, Column : Positive) return String;
   procedure Clear (Item : in out Table_Type);
   function Row_Count (Item : Table_Type) return Natural;
   function Column_Count (Item : Table_Type) return Natural;
   procedure Select_Row (Item : in out Table_Type; Row : Natural);
   function Selected_Row (Item : Table_Type) return Natural;
   -- Selection and activation are user events; setters are silent.
   procedure On_Select (Item : in out Table_Type);
   procedure On_Activate (Item : in out Table_Type);
   -- Clickable column headers emit their one-based index. NAT does not sort rows.
   procedure On_Column_Click (Item : in out Table_Type; Column : Positive);
private
   type Table_Type is new Widgets.Widget_Type with null record;
end NAT.GUI.Tables;
