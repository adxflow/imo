with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;

package body GUI.Utils is
   function Text (Value : String) return Unbounded_String is (To_Unbounded_String (Value));

   function Image (Id : Id_Type) return String is
     (Ada.Strings.Fixed.Trim (Id_Type'Image (Id), Both));

   function Image (Value : Integer) return String is
     (Ada.Strings.Fixed.Trim (Integer'Image (Value), Both));
end GUI.Utils;
