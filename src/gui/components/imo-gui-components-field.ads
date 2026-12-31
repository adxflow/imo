with Ada.Strings.Unbounded;
with NAT.Entries;
with NAT.Labels;
with NAT.Panels;

package IMO.GUI.Components.Field is
   type Entry_Field_Type is tagged limited private;

   procedure Create (Item : in out Entry_Field_Type;
                     Parent : in out NAT.Panels.Panel_Type; Caption : String);
   procedure Set_Text (Item : in out Entry_Field_Type; Value : String);
   function Get_Text (Item : Entry_Field_Type) return String;
   procedure Set_Error (Item : in out Entry_Field_Type; Message : String);
   procedure Clear_Error (Item : in out Entry_Field_Type);
   function Has_Error (Item : Entry_Field_Type) return Boolean;

private
   type Entry_Field_Type is tagged limited record
      Panel   : NAT.Panels.Panel_Type;
      Label   : NAT.Labels.Label_Type;
      Input   : NAT.Entries.Entry_Type;
      Caption : Ada.Strings.Unbounded.Unbounded_String;
      Invalid : Boolean := False;
   end record;
end IMO.GUI.Components.Field;
