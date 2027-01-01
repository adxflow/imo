with NAT.GUI.Backend.Mock;

-- Selected by nat.gpr at build time; no runtime backend selection.
package NAT.GUI.Backend.Selected renames NAT.GUI.Backend.Mock;
