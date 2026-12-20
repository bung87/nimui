## Registry coordinating mutually exclusive radio buttons within an OptionBox group.

import std/tables
import ../core/component
export component

type
  OptionBoxGroups* = ref object
    groups: Table[string, seq[Component]]

var gOptionBoxGroupsInstance: OptionBoxGroups = nil

# --- forward declarations (auto) ---
proc instance*(): OptionBoxGroups
proc add*(self: OptionBoxGroups, name: string, box: Component)
proc setSelection*(self: OptionBoxGroups, target: Component, selected: bool)
proc instance*(): OptionBoxGroups =
  if gOptionBoxGroupsInstance.isNil:
    gOptionBoxGroupsInstance = OptionBoxGroups(groups: initTable[string, seq[Component]]())
  gOptionBoxGroupsInstance

proc prune(self: OptionBoxGroups) =
  ## members from views that have been disposed must not receive selection changes any more
  for gname, members in self.groups.mpairs:
    var i = members.high
    while i >= 0:
      if members[i].isNil or members[i].isDisposed: members.delete(i)
      dec i

proc add*(self: OptionBoxGroups, name: string, box: Component) =
  if name.len == 0 or box.isNil: return
  self.prune()
  for gname, members in self.groups.mpairs:
    if gname != name:
      let i = members.find(box)
      if i >= 0: members.delete(i)
  if not self.groups.hasKey(name):
    self.groups[name] = @[]
  if box notin self.groups[name]:
    self.groups[name].add(box)

proc setSelection*(self: OptionBoxGroups, target: Component, selected: bool) =
  if target.isNil or target.isDisposed: return
  self.prune()
  let groupName = target.behaviours.get("componentGroup").toString()
  if not self.groups.hasKey(groupName): return

  if selected:
    for other in self.groups[groupName]:
      if other != target:
        other.behaviours.set("selected", toVariant(false))
