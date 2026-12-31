# IMO embedded icons

Each child package of `IMO.GUI.Icon` contains the complete encoded PNG as an Ada
`Stream_Element_Array` constant. Use `IMO.GUI.Icon.Get_Icon ("meter")` by name
or access `IMO.GUI.Icon.Meter.PNG` directly. Unknown names raise Constraint_Error.
The original asset name "gauge" is also accepted.

The original 20×20 PNG bytes are unchanged, taken from the user-supplied
`ADX-Immobilienverwaltung-NAT-0.2.1-RecordPages(1).zip`, directory
`data/icons/`. No PNG files, file access or working directory are needed
at runtime. The original separate PNGs remain available in Git history.
No icon artwork is bundled with NAT itself.

The source archive did not include a separate icon license or attribution
notice; verify the original icon provenance/licensing before external
distribution.
