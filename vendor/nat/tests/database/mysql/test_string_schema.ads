package Test_String_Schema is
   Create_SQL : constant String :=
     "CREATE TABLE nat_database_strings (id INTEGER PRIMARY KEY, payload VARCHAR(2048))";
   Match_SQL : constant String := "payload = ?";
end Test_String_Schema;
