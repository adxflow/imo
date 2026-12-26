with IMO.Types;
with NAT.Windows;

package IMO_NAT_Editors is
   -- No_Id creates a new entity; any other Id opens an existing one.
   -- Return True only after a successful explicit Save.
   function Edit_Property
     (Window : in out NAT.Windows.Window_Type; Id : IMO.Types.Id_Type)
      return Boolean;

   function Edit_Building
     (Window : in out NAT.Windows.Window_Type; Id : IMO.Types.Id_Type)
      return Boolean;

   function Edit_Unit
     (Window : in out NAT.Windows.Window_Type; Id : IMO.Types.Id_Type)
      return Boolean;
end IMO_NAT_Editors;
