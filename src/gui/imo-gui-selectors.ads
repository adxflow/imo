with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;
with IMO.Types; use IMO.Types;
with NAT.Labels;
with NAT.Panels;
with NAT.Selectors;

package IMO.GUI.Selectors is
   type Selector_Field_Type is tagged limited private;

   procedure Create (Item : in out Selector_Field_Type;
                     Parent : in out NAT.Panels.Panel_Type; Caption : String);
   procedure Add_Item (Item : in out Selector_Field_Type; Id : Id_Type; Caption : String);
   procedure Clear (Item : in out Selector_Field_Type);
   function Count (Item : Selector_Field_Type) return Natural;
   function Get_Id (Item : Selector_Field_Type) return Id_Type;
   procedure Set_Id (Item : in out Selector_Field_Type; Id : Id_Type);
   procedure Select_Only_Item (Item : in out Selector_Field_Type);
   function Get_Caption (Item : Selector_Field_Type; Id : Id_Type) return String;
   procedure Set_Error (Item : in out Selector_Field_Type; Message : String);
   procedure Clear_Error (Item : in out Selector_Field_Type);
   function Has_Error (Item : Selector_Field_Type) return Boolean;

private
   type Selection_Record_Type is record
      Id      : Id_Type;
      Caption : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   package Selection_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Selection_Record_Type);

   type Selector_Field_Type is tagged limited record
      Panel   : NAT.Panels.Panel_Type;
      Label   : NAT.Labels.Label_Type;
      Input   : NAT.Selectors.Selector_Type;
      Caption : Ada.Strings.Unbounded.Unbounded_String;
      Items   : Selection_Vectors.Vector;
      Invalid : Boolean := False;
   end record;
end IMO.GUI.Selectors;
