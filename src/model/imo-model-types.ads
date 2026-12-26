package IMO.Model.Types is
   type Id_Type is new Long_Long_Integer range 0 .. Long_Long_Integer'Last;
   No_Id : constant Id_Type := 0;

   type Flaeche_Type is delta 0.01 digits 12;
end IMO.Model.Types;
