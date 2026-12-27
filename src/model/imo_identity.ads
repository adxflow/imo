-- Independent identity vocabulary shared by the root and Model.
package IMO_Identity is
   pragma Pure;

   type Id_Type is new Long_Long_Integer range 0 .. Long_Long_Integer'Last;
   No_Id : constant Id_Type := 0;
end IMO_Identity;
