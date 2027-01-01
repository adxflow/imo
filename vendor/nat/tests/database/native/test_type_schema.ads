package Test_Type_Schema is
   Create_SQL : constant String :=
     "CREATE TABLE nat_database_ada_types ("
     & "id INTEGER PRIMARY KEY, i_val BIGINT, r_val DOUBLE PRECISION, "
     & "t_val VARCHAR(2048), ts_val TIMESTAMP, bin_val BLOB, "
     & "b_val BOOLEAN)";
end Test_Type_Schema;
