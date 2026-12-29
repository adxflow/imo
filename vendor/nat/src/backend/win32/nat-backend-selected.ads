with NAT.Backend.Win32;

-- Selected by nat.gpr at build time; no runtime backend selection.
package NAT.Backend.Selected renames NAT.Backend.Win32;
