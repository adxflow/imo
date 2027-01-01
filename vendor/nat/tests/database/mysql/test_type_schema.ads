package Test_Type_Schema is
   -- MySQL DATETIME/TIMESTAMP are limited
   -- to microseconds, so text preserves the entire Ada.Calendar.Time value.
   Create_SQL : constant String :=
     "CREATE TABLE nat_database_ada_types ("
     & "id BIGINT PRIMARY KEY, i_val BIGINT, r_val DOUBLE, t_val TEXT, "
     & "ts_val VARCHAR(40) CHARACTER SET ascii, bin_val LONGBLOB, "
     & "b_val BOOLEAN) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4";
end Test_Type_Schema;
