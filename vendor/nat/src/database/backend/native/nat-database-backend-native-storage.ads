private package NAT.Database.Backend.Native.Storage is
   function Find_Table (Tables : Table_Vectors.Vector; Name : Unbounded_String)
      return Natural;
   function Find_Column (Table : Table_Type; Name : Unbounded_String)
      return Positive;
   procedure Create (Tables : in out Table_Vectors.Vector; Cmd : Command_Type);
   function Checked_Value (Column : Column_Type; Item : Value_Type) return Value_Type;
   function Primary_Key (Columns : Column_Vectors.Vector) return Natural;
   procedure Append_Row (Table : in out Table_Type; Row : Row_Type);
   function Build_Keys
     (Columns : Column_Vectors.Vector; Rows : Row_Vectors.Vector)
      return Key_Sets.Set;
end NAT.Database.Backend.Native.Storage;
